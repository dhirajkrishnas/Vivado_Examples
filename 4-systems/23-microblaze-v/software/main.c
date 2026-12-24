// Runs on MicroBlaze V. The addresses come from the Address Editor of the block design.
#include <stdint.h>

#define PANEL(offset) (*(volatile uint32_t *)(0x44A00000 + (offset)))      // lesson 21
#define UART(offset)  (*(volatile uint32_t *)(0x40600000 + (offset)))      // AXI UART Lite

enum { ID = 0x00, LEDS = 0x04, BRIGHTNESS = 0x08, SWITCHES = 0x0C, PRESSES = 0x10 };
enum { RX_DATA = 0x0, TX_DATA = 0x4, STATUS = 0x8, RX_VALID = 1, TX_FULL = 8 };

static void put_char(char c) {
    while (UART(STATUS) & TX_FULL) { }
    UART(TX_DATA) = c;
}

static void print(const char *text) { while (*text) put_char(*text++); }

static void print_hex(uint32_t v) {
    for (int shift = 28; shift >= 0; shift -= 4) put_char("0123456789ABCDEF"[(v >> shift) & 15]);
}

int main(void) {
    uint32_t brightness = 128;
    PANEL(BRIGHTNESS) = brightness;
    print("Panel ");                                        // together 16 letters: they fit into
    print_hex(PANEL(ID));                                   // the buffer of the UART, so the
    print("\r\n");                                          // program does not wait for them

    for (;;) {
        PANEL(LEDS) = PANEL(SWITCHES);                      // the LEDs follow the switches
        if (PANEL(PRESSES)) print("Button\r\n");
        if (UART(STATUS) & RX_VALID) {
            char c = UART(RX_DATA);
            if (c == '+')      brightness += 1 + brightness / 4;
            else if (c == '-') brightness -= brightness / 4;
            else print("Type + or - to change the brightness\r\n");
            if (brightness > 255) brightness = 255;
            PANEL(BRIGHTNESS) = brightness;
            print("Brightness ");
            print_hex(brightness);
            print("\r\n");
        }
    }
}
