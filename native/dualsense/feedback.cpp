#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <setupapi.h>
extern "C" {
#include <hidsdi.h>
}
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/godot.hpp>
#include <atomic>
#include <thread>
#include <vector>
#include <algorithm>
using namespace godot;
#include "speaker.h"

namespace {
#include "report.h"

struct Pad {
    HANDLE handle = INVALID_HANDLE_VALUE;
    DWORD length = 0;
    unsigned sequence = 0;
    bool routed = false;

    void close() {
        if (handle != INVALID_HANDLE_VALUE) CloseHandle(handle);
        handle = INVALID_HANDLE_VALUE;
        routed = false;
    }
    ~Pad() { close(); }

    bool connect() {
        GUID guid;
        HidD_GetHidGuid(&guid);
        auto list = SetupDiGetClassDevsW(&guid, nullptr, nullptr, DIGCF_DEVICEINTERFACE | DIGCF_PRESENT);
        if (list == INVALID_HANDLE_VALUE) return false;
        SP_DEVICE_INTERFACE_DATA iface = {sizeof(iface)};
        for (DWORD i = 0; SetupDiEnumDeviceInterfaces(list, nullptr, &guid, i, &iface); ++i) {
            DWORD bytes = 0;
            SetupDiGetDeviceInterfaceDetailW(list, &iface, nullptr, 0, &bytes, nullptr);
            if (!bytes) continue;
            std::vector<BYTE> storage(bytes);
            auto detail = reinterpret_cast<SP_DEVICE_INTERFACE_DETAIL_DATA_W *>(storage.data());
            detail->cbSize = sizeof(*detail);
            if (!SetupDiGetDeviceInterfaceDetailW(list, &iface, detail, bytes, nullptr, nullptr)) continue;
            auto path = detail->DevicePath;
            if (!wcsstr(path, L"vid_054c") && !wcsstr(path, L"vid&0002054c")) continue;
            HANDLE h = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                                   OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
            if (h == INVALID_HANDLE_VALUE) continue;
            HIDD_ATTRIBUTES attr = {sizeof(attr)};
            PHIDP_PREPARSED_DATA data = nullptr;
            HIDP_CAPS caps{};
            if (HidD_GetAttributes(h, &attr) && attr.VendorID == 0x054c &&
                (attr.ProductID == 0x0ce6 || attr.ProductID == 0x0df2) && HidD_GetPreparsedData(h, &data)) {
                HidP_GetCaps(data, &caps);
                HidD_FreePreparsedData(data);
            }
            if (caps.UsagePage != 1 || caps.Usage != 5 ||
                (caps.OutputReportByteLength != 48 && caps.OutputReportByteLength != 78)) {
                CloseHandle(h);
                continue;
            }
            if (handle != INVALID_HANDLE_VALUE) { // ambiguous physical target
                CloseHandle(h);
                close();
                break;
            }
            handle = h;
            length = caps.OutputReportByteLength;
        }
        SetupDiDestroyDeviceInfoList(list);
        return handle != INVALID_HANDLE_VALUE;
    }

    bool send(int state, bool speaker = false) {
        BYTE report[78]{};
        compose(report, length == 78, sequence++, state, speaker);
        if (routed && !speaker) report[1] |= 0x80; // restore stereo headset output
        routed = speaker;
        OVERLAPPED op{};
        op.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
        if (!op.hEvent) return false;
        DWORD written = 0;
        BOOL ok = WriteFile(handle, report, length, &written, &op);
        if (!ok && GetLastError() == ERROR_IO_PENDING) {
            if (WaitForSingleObject(op.hEvent, 100) != WAIT_OBJECT_0) CancelIoEx(handle, &op);
            ok = GetOverlappedResult(handle, &op, &written, TRUE);
        }
        CloseHandle(op.hEvent);
        return ok && written == length;
    }
};
}

class RelayFeedback : public RefCounted {
    GDCLASS(RelayFeedback, RefCounted)
    std::atomic<int> desired{-1};
    HANDLE wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    std::thread worker;
    Speaker speaker;
    ULONGLONG beep_until = 0;
    void run() {
        Pad pad;
        for (;;) {
            int state = desired.load();
            if (state < 0) {
                if (pad.handle != INVALID_HANDLE_VALUE) pad.send(-1);
                beep_until = 0;
                speaker.close();
                pad.close();
                if (state == -2) return;
                WaitForSingleObject(wake, INFINITE);
                continue;
            }
            if (pad.handle != INVALID_HANDLE_VALUE || pad.connect()) {
                if (pad.length == 48) speaker.open();
                bool play = speaker.take();
                if (play)
                    beep_until = GetTickCount64() + 80 + ULONGLONG(speaker.current.pcm.size() / (48.0 * speaker.current.pitch));
                if (!pad.send(state, speaker.device && GetTickCount64() < beep_until) ||
                    (play && !speaker.play())) {
                    speaker.close();
                    pad.close();
                }
            }
            WaitForSingleObject(wake, pad.handle == INVALID_HANDLE_VALUE ? 2000 : (pad.routed ? 60 : 500));
        }
    }
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("play_beep", "pcm", "gain", "pitch"), &RelayFeedback::play_beep);
        ClassDB::bind_method(D_METHOD("update_pad", "health", "mode"), &RelayFeedback::update_pad);
    }
public:
    bool play_beep(const PackedByteArray &pcm, double gain, double pitch) {
        if (desired.load() < 0 || !speaker.enqueue(pcm, gain, pitch)) return false;
        SetEvent(wake);
        return true;
    }
    void update_pad(int health, int mode) {
        int state = health < 0 ? -1 : std::clamp(health, 0, 100) | ((mode & 15) << 8);
        if (!wake || desired.exchange(state) == state) return;
        if (!worker.joinable()) worker = std::thread(&RelayFeedback::run, this);
        SetEvent(wake);
    }
    ~RelayFeedback() {
        desired = -2;
        if (wake) SetEvent(wake);
        if (worker.joinable()) worker.join();
        if (wake) CloseHandle(wake);
    }
};

extern "C" __declspec(dllexport) GDExtensionBool relay_feedback_init(
        GDExtensionInterfaceGetProcAddress proc, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    GDExtensionBinding::InitObject obj(proc, lib, init);
    obj.register_initializer([](ModuleInitializationLevel level) {
        if (level == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(RelayFeedback);
    });
    obj.register_terminator([](ModuleInitializationLevel) {});
    obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return obj.init();
}
