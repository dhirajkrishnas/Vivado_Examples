// Snake, on a processor of our own.
//
//   buttons   steer
//   sw[0]     the snake steers itself
//   sw[14]    pause
//   sw[15]    no waiting between the steps, for the simulation
#include <stdint.h>

#define LEDS     (*(volatile uint32_t *)0x10000000)
#define SERIAL   (*(volatile uint32_t *)0x10000004)
#define SWITCHES (*(volatile uint32_t *)0x10000008)
#define CYCLES   (*(volatile uint32_t *)0x1000000C)
#define BUTTONS  (*(volatile uint32_t *)0x10000010)
#define SCREEN   ((volatile uint32_t *)0x20000000)

enum { FLOOR = 0, WALL = 1, SNAKE = 2, HEAD = 3, FOOD = 4, DIGIT = 5, FLOOR2 = 6 };
enum { UP, DOWN, LEFT, RIGHT };
enum { W = 38, H = 26, LONGEST = W * H };           // the field, in squares of 2 x 2 blocks

static uint8_t  field[H][W];                        // what is on each square
static uint16_t body[LONGEST];                      // a ring: x + 256 * y
static int      head, length, direction, score;
static int      food;                               // where it is, as x + 256 * y
static uint32_t pressed;                            // the buttons seen since the last step
static uint32_t chance = 0xACE1;

static uint32_t random_below(uint32_t n) {          // xorshift, then scale without dividing
    chance ^= chance << 13; chance ^= chance >> 17; chance ^= chance << 5;
    uint32_t r = chance & 0xFFFF, sum = 0;
    for (; n; n >>= 1, r <<= 1) if (n & 1) sum += r;
    return sum >> 16;
}

static void stir(void) {                            // no two games have a button press in the same cycles
    chance ^= CYCLES;
    if (!chance) chance = 1;                        // xorshift can never leave 0
}

static void block(int column, int line, int colour) {
    SCREEN[(line << 6) + (line << 4) + column] = colour;          // line * 80 + column
}

static void square(int x, int y, int what) {
    field[y][x] = what;
    int colour = (what == FLOOR && ((x + y) & 1)) ? FLOOR2 : what;
    int column = 2 * x + 2, line = 2 * y + 7;
    block(column, line, colour);     block(column + 1, line, colour);
    block(column, line + 1, colour); block(column + 1, line + 1, colour);
}

static void show_score(void) {
    static const uint16_t shape[10] = {             // 3 x 5 dots each, top left first
        0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF};
    int digits[3] = {0, 0, score};
    while (digits[2] >= 100) { digits[2] -= 100; digits[0]++; }
    while (digits[2] >= 10)  { digits[2] -= 10;  digits[1]++; }
    for (int d = 0; d < 3; d++)
        for (int i = 0, bit = 14; bit >= 0; i++, bit--) {
            int line = 0, column = i;
            while (column >= 3) { column -= 3; line++; }
            block(66 + 4 * d + column, 1 + line, (shape[digits[d]] >> bit) & 1 ? DIGIT : FLOOR);
        }
    LEDS = score;
}

static void place_food(void) {
    int x, y;
    do { x = random_below(W); y = random_below(H); } while (field[y][x] != FLOOR);
    square(x, y, FOOD);
    food = x + 256 * y;
}

static int look(int p, int way) {                   // the square next to p, or -1 at the wall
    int x = p & 255, y = p >> 8;
    if (way == UP) y--; else if (way == DOWN) y++; else if (way == LEFT) x--; else x++;
    return (x < 0 || y < 0 || x >= W || y >= H) ? -1 : x + 256 * y;
}

static int is_free(int p) {
    return p >= 0 && (field[p >> 8][p & 255] == FLOOR || field[p >> 8][p & 255] == FOOD);
}

static int choose(void) {                           // the way the snake goes next
    int p = body[head], want = direction;
    uint32_t b = pressed | BUTTONS;
    pressed = 0;
    if (SWITCHES & 1) {                             // towards the food, but never into something
        int x = p & 255, y = p >> 8, fx = food & 255, fy = food >> 8;
        want = fx < x ? LEFT : fx > x ? RIGHT : fy < y ? UP : DOWN;
        if (!is_free(look(p, want)) && fy != y) want = fy < y ? UP : DOWN;
        for (int way = 0; way < 4 && !is_free(look(p, want)); way++) want = way;
        return want;
    }
    if (b) stir();
    if (direction == LEFT || direction == RIGHT) {  // only a turn to the side counts
        if (b & 1) want = UP;
        if (b & 2) want = DOWN;
    } else {
        if (b & 4) want = LEFT;
        if (b & 8) want = RIGHT;
    }
    return want;
}

static void wait(uint32_t cycles) {                 // and remember even a short press of a button
    uint32_t start = CYCLES;
    while (CYCLES - start < cycles) pressed |= BUTTONS;
}

static void new_game(void) {
    for (int line = 0; line < 60; line++)
        for (int column = 0; column < 80; column++)
            block(column, line, line >= 6 && (line == 6 || line == 59 || column < 2 || column > 77) ? WALL : FLOOR);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) square(x, y, FLOOR);
    head = 3; length = 4; score = 0; direction = RIGHT; pressed = 0;
    for (int i = 0; i < 4; i++) { body[i] = (10 + i) + 256 * 13; square(10 + i, 13, i == 3 ? HEAD : SNAKE); }
    place_food();
    show_score();
}

static void print(const char *text) {
    while (*text) { while (!SERIAL) { } SERIAL = *text++; }
}

int main(void) {
    for (;;) {
        new_game();
        print("New game\r\n");
        for (;;) {
            if (!(SWITCHES & 0x8000)) wait(9000000 - 40000 * (score < 100 ? score : 100));      // 90 ms, then faster
            while (SWITCHES & 0x4000) { }
            direction = choose();
            int next = look(body[head], direction);
            if (!is_free(next)) break;

            int ate = field[next >> 8][next & 255] == FOOD;
            if (!ate) {                             // the tail leaves its square
                int tail = head - length + 1;
                if (tail < 0) tail += LONGEST;
                square(body[tail] & 255, body[tail] >> 8, FLOOR);
            }
            square(body[head] & 255, body[head] >> 8, SNAKE);
            if (++head == LONGEST) head = 0;
            body[head] = next;
            square(next & 255, next >> 8, HEAD);
            if (ate) {
                length++;
                score++;
                show_score();
                if (length == LONGEST) { print("You won!\r\n"); break; }      // no room for more food
                place_food();
                print("Yum\r\n");
            }
        }
        print("Game over\r\n");
        wait((SWITCHES & 0x8000) ? 1000 : 200000000);
        stir();                                     // so only the first food after switching on is always the same
    }
}
