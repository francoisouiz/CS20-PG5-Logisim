const int REG_PIN = 2;
const int CLK_PIN = 3;
const int OUT_PIN[4] = {A0, A1, A2, A3};

// DMU
uint8_t DMU[16] = {3, 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0};

uint16_t make_instruction(int op, int dest, int a, int b) {
  const int MASK = 0xF;
  op &= MASK;
  dest &= MASK;
  a &= MASK;
  b &= MASK;
  return (op << 12) | (dest << 8) | (a << 4) | b;
}

// IMU
const int IMU_LEN = 16;
uint16_t IMU[IMU_LEN] = {
  make_instruction(0b0100, 2, 0, 1),
  make_instruction(0b1110, 3, 1, 2),
  make_instruction(0b0010, 4, 0, 1),
  make_instruction(0b0101, 5, 0, 1),
  make_instruction(0b0000, 0, 0, 1),
  0, 0, 0,
  0, 0, 0, 0,
  0, 0, 0, 0
};

void push_register(uint8_t data_pin, uint8_t clk_pin, uint8_t value) {
  for (int i = 0; i < 8; i++) {
    digitalWrite(data_pin, value >> (7 - i) & 1);
    digitalWrite(clk_pin, HIGH);
    digitalWrite(clk_pin, LOW);
  }
}

void load_all(uint8_t a, uint8_t b, uint8_t s) {
  uint8_t byte2 = s & 0x7;
  uint8_t byte1 = ((b & 0xF) << 4) | (a & 0xF);
  push_register(REG_PIN, CLK_PIN, byte2);
  push_register(REG_PIN, CLK_PIN, byte1);
  digitalWrite(REG_PIN, LOW);
}

uint8_t get_C() {
  uint8_t res = 0;
  for (int i = 0; i < 4; i++) {
    res |= (digitalRead(OUT_PIN[i]) & 1) << i;
  }
  return res;
}

void exec(uint16_t instruction, int pc) {
  uint8_t op = (instruction >> 12) & 0xF;
  uint8_t dest = (instruction >> 8) & 0xF;
  uint8_t a = (instruction >> 4) & 0xF;
  uint8_t b = instruction & 0xF;
  uint8_t s_3 = (op >> 3) & 1;
  uint8_t s = op & 0x7;
  Serial.println("------");
  if (s == 0b000 || s == 0b111) {
    Serial.println("skipped");
    Serial.println("------");
    return;
  }
  uint8_t val_a = DMU[a] & 0xF;
  uint8_t val_b = s_3 ? b : (DMU[b] & 0xF);
  load_all(val_a, val_b, s);
  delay(1);
  uint8_t c = get_C();
  DMU[dest] = c;
  Serial.print("pc=");
  Serial.print(pc);
  Serial.print(", op=");
  Serial.print(op);
  Serial.print(" A=");
  Serial.print(val_a);
  Serial.print(", B=");
  Serial.print(val_b);
  Serial.print(", C=");
  Serial.println(c);
  Serial.println("------");
}

void setup() {
  Serial.begin(9600);
  pinMode(REG_PIN, OUTPUT);
  pinMode(CLK_PIN, OUTPUT);
  digitalWrite(CLK_PIN, LOW);
  for (int i = 0; i < 4; i++) {
    pinMode(OUT_PIN[i], INPUT);
  }
  for (int i = 0; i < IMU_LEN; i++) {
    exec(IMU[i], i);
    delay(1000);
  }
  Serial.println("DONE");
  for (int i = 0; i < 16; i++) {
    Serial.print(i);
    Serial.print(": ");
    Serial.println(DMU[i]);
  }
}

void loop() {

}