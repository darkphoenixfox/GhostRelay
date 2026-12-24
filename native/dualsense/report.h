#pragma once
// SDL retains rumble. Enable the speaker path only with a USB audio endpoint.
void compose(BYTE *out, bool wireless, int sequence, int state, bool speaker = false) {
    out[0] = wireless ? 0x31 : 0x02;
    if (wireless) {
        out[1] = (sequence & 15) << 4;
        out[2] = 0x10;
    }
    BYTE *body = out + (wireless ? 3 : 1);
    body[0] = 0x0c;
    body[1] = 0x04;
    if (speaker && !wireless) {
        body[0] |= 0xa0;
        body[5] = 85;
        body[7] = 0x30; // right audio channel to built-in speaker
    }
    BYTE *right = body + 10, *left = body + 21;
    right[0] = left[0] = 0x05; // release
    int hp = state & 255;
    int gun = (state >> 8) & 7;
    bool between_beats = (state & (8 << 8)) != 0;
    if (state < 0) {
        body[46] = 80;
    } else {
        body[44] = std::min(255, (100 - hp) * 5);
        body[45] = std::min(220, hp * hp / 12);
        if (between_beats) {
            body[44] = 15;
            body[45] = 0;
        }
        if (gun & 4) {
            left[0] = 1;
            left[1] = 48;
            left[2] = (gun & 2) ? 26 : 15;
        }
        if (gun & 3) {
            // Weapon mode, start at zone 2 and break at zone 5 or 6.
            right[0] = 0x25;
            right[1] = (gun & 2) ? 0x44 : 0x24;
            right[3] = (gun & 2) ? 6 : 3;
        }
    }
    if (wireless) {
        DWORD crc = 0xffffffff;
        for (int i = -1; i < 74; ++i) {
            crc ^= i < 0 ? 0xa2 : out[i];
            for (int bit = 0; bit < 8; ++bit)
                crc = (crc >> 1) ^ ((crc & 1) ? 0xedb88320u : 0);
        }
        crc = ~crc;
        memcpy(out + 74, &crc, 4);
    }
}

