#define NOMINMAX
#include <windows.h>
#include <algorithm>
#include <cassert>
#include "report.h"

int main() {
    BYTE pistol[48]{}, shotgun[48]{}, reset[48]{}, bt[78]{};
    compose(pistol, false, 0, (5 << 8) | 100);
    compose(shotgun, false, 0, (6 << 8) | 10);
    compose(reset, false, 0, -1);
    compose(bt, true, 1, (5 << 8) | 100);
    assert(pistol[0] == 2 && pistol[1] == 12 && pistol[2] == 4);
    assert(pistol[45] == 0 && pistol[46] == 220);
    assert(shotgun[45] == 255 && shotgun[46] < 10);
    assert(pistol[11] == 0x25 && pistol[12] == 0x24 && pistol[22] == 1);
    assert(shotgun[12] == 0x44 && shotgun[14] > pistol[14]);
    assert(reset[11] == 5 && reset[22] == 5);
    assert(bt[0] == 0x31 && bt[1] == 16 && bt[2] == 16);
    assert(memcmp(bt+3, pistol+1, 47) == 0);
    assert(pistol[24] == 15 && shotgun[24] == 26);
    BYTE dim[48]{}, dim_bt[78]{};
    compose(dim, false, 0, (14 << 8) | 10);
    compose(dim_bt, true, 0, (14 << 8) | 10);
    assert(dim[45] == 15 && dim[46] == 0);
    assert(memcmp(dim, shotgun, 45) == 0);
    assert(memcmp(dim_bt + 3, dim + 1, 47) == 0);
    BYTE audio[48]{};
    compose(audio, false, 0, 100, true);
    assert(audio[1] == 0xac && audio[6] == 85 && audio[8] == 0x30);
    DWORD crc;
    memcpy(&crc, bt+74, 4);
    assert(crc == 0xf75e353cu);
}
