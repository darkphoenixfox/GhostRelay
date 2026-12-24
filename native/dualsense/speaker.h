#pragma once
#include <mmsystem.h>
#include <mutex>
#pragma comment(lib, "winmm.lib")

// Single short voice. A new menu action replaces the previous click.
struct Speaker {
    HWAVEOUT device = nullptr;
    WAVEHDR header{};
    std::vector<short> samples;
    // Latest request wins. Only the worker touches WinMM or the live buffer.
    std::mutex lock;
    struct Request {
        std::vector<short> pcm;
        double gain = 0, pitch = 1;
    } pending, current;
    std::atomic<bool> available{false};
    ULONGLONG retry = 0;

    void close() {
        std::lock_guard<std::mutex> guard(lock);
        available = false;
        pending.pcm.clear();
        if (!device) return;
        waveOutReset(device);
        if (header.dwFlags & WHDR_PREPARED) waveOutUnprepareHeader(device, &header, sizeof(header));
        waveOutClose(device);
        device = nullptr;
    }
    ~Speaker() { close(); }

    void open() {
        if (device && !available) close();
        if (device || GetTickCount64() < retry) return;
        retry = GetTickCount64() + 3000;
        UINT selected = WAVE_MAPPER;
        for (UINT i = 0; i < waveOutGetNumDevs(); ++i) {
            WAVEOUTCAPSW caps{};
            if (waveOutGetDevCapsW(i, &caps, sizeof(caps))) continue;
            if (!wcsstr(caps.szPname, L"DualSense")) continue;
            if (selected != WAVE_MAPPER) return;
            selected = i;
        }
        if (selected == WAVE_MAPPER) return;
        WAVEFORMATEX fmt{WAVE_FORMAT_PCM, 2, 48000, 192000, 4, 16, 0};
        std::lock_guard<std::mutex> guard(lock);
        available = waveOutOpen(&device, selected, &fmt, 0, 0, CALLBACK_NULL) == MMSYSERR_NOERROR;
        if (!available) device = nullptr;
    }

    bool enqueue(const PackedByteArray &pcm, double gain, double pitch) {
        std::unique_lock<std::mutex> guard(lock, std::try_to_lock);
        if (!guard || !available || pcm.size() < 4 || pcm.size() > 192000 ||
            !(pitch >= 0.25 && pitch <= 3 && gain > 0 && gain <= 1)) return false;
        pending.pcm.resize(pcm.size()/2);
        memcpy(pending.pcm.data(), pcm.ptr(), pending.pcm.size()*2);
        pending.gain = gain;
        pending.pitch = pitch;
        return true;
    }

    bool take() {
        std::lock_guard<std::mutex> guard(lock);
        if (!available || pending.pcm.empty()) return false;
        std::swap(current, pending);
        pending.pcm.clear();
        return true;
    }

    bool play() {
        const auto &pcm = current.pcm;
        const double gain = current.gain, pitch = current.pitch;
        if (header.dwFlags & WHDR_PREPARED) {
            if (!(header.dwFlags & WHDR_DONE)) waveOutReset(device);
            if (waveOutUnprepareHeader(device, &header, sizeof(header))) return false;
        }
        const int frames = int(pcm.size() / pitch);
        const auto *src = pcm.data();
        samples.resize(frames * 2);
        for (int i = 0; i < frames; ++i) {
            double pos = i * pitch;
            int a = int(pos), b = std::min(a + 1, int(pcm.size()) - 1);
            samples[2*i] = 0;
            samples[2*i+1] = short((src[a] + (src[b]-src[a]) * (pos-a)) * gain);
        }
        header = {};
        header.lpData = reinterpret_cast<char *>(samples.data());
        header.dwBufferLength = DWORD(samples.size() * sizeof(short));
        if (waveOutPrepareHeader(device, &header, sizeof(header)) ||
            waveOutWrite(device, &header, sizeof(header))) {
            available = false;
            return false;
        }
        return true;
    }
};
