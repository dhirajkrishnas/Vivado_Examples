// Runs on our own processor: no operating system, no library, only addresses.
#include <stdint.h>

#define LEDS   (*(volatile uint32_t *)0x10000000)
#define SERIAL (*(volatile uint32_t *)0x10000004)
#define CYCLES (*(volatile uint32_t *)0x1000000C)

static void put_char(char c) {
    while (!SERIAL) { }             // wait until the last one is on its way
    SERIAL = c;
}

static void print(const char *text) {
    while (*text) put_char(*text++);
}

static void print_number(uint32_t n) {
    char digits[10];
    int length = 0;
    do { digits[length++] = '0' + n % 10; n /= 10; } while (n);
    while (length) put_char(digits[--length]);
}

static int is_prime(uint32_t n) {
    for (uint32_t d = 2; d * d <= n; d++)
        if (n % d == 0) return 0;
    return n >= 2;
}

int main(void) {
    int found = 0;
    print("Hello from RISC-V!\r\nPrimes:");
    uint32_t start = CYCLES;
    for (uint32_t n = 0; n < 60; n++) {
        if (is_prime(n)) {
            put_char(' ');
            print_number(n);
            LEDS = ++found;
        }
    }
    uint32_t used = CYCLES - start;
    print("\r\nCycles: ");
    print_number(used);
    print("\r\n");
    return 0;
}
