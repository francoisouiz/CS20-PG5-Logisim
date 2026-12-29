#import "@preview/ilm:3.1.0": *
#set text(lang: "en")

#import "@preview/itemize:0.2.0" as el
#set enum(numbering: "1.1.")
#show: el.default-enum-list.with(auto-resuming: auto)
#set page(paper: "a4", margin: 1in)
#set par(justify: true)

#let comment = block.with(
  width: 100%,
  fill: rgb("#c08e8e"),
  inset: 8pt,
  radius: 4pt,
)

#show: ilm.with(
  title: [CS20 Project Report],
  authors: (
    "PG-05",
    "Gabriel Castillo, Mat San Juan, Ieuan Vinluan",
    "Nathan Candelaria, Adam Lanuza, Francois Zingapan",

  ),
  date: datetime(year: 2026, month: 12, day: 30),
)

#show raw.where(block: true): block.with(
  fill: luma(240),
  inset: 10pt,
  radius: 4pt,
  width: 100%,
)

// Display cover page.
#cover-page()

// Display table of contents.
#outline()

/*===========================|
|      START OF CONTENT      |
|===========================*/
= Simpler CS 20 Machine (Pt.1)
== Design

=== Memory Units

The Instruction Memory Unit (IMU) and the Data Memory Unit (DMU) are handled by the Arduino. It maintains two arrays.

The IMU is a length-$16$ array of $16$ bits each, storing the program's instructions. The DMU is a length-$16$ array of $4$ bits each. The Arduino fetches and decodes the instructions, retrieves operands from the IMU, loads the appropriate values into the registers, and writes the output of the ALU back into the DMU.

==== Arduino

The Arduino code driving the machine is shown below. The IMU and DMU are `uint8_t` arrays. Some elements of the DMU are initialized; specifically, `DMU[0] = 3` and `DMU[1] = 5`, and the rest are initialized to `0`. The IMU is initialized with some instructions, too.

The table below gives the purposes of each function.
#figure(
  table(
    columns: 2,
    align: (center + horizon),
    stroke: (x: none),
    table.header([Function], [Purpose]),
    [`make_instruction`], [Creates a 16-bit instruction word from given operation `op`, destination `dest`, first input `a`, and second input `b`.],
    [`push_register`], [Loads an 8-bit value onto an 8-bit SIPO register.],
    [`load_all`], [Loads the inputs $A$, $B$, and $O P$ onto the two 8-bit registers in the circuit.],
    [`get_C`], [Retrieves the output `C` from the output pins in the circuit.],
    [`exec`], [Executes an instruction word. If $O P in {0000_2, 0111_2, 1000_2, 1111_2}$, nothing is written to DMU; otherwise, the result $C$ is written to DMU.],
    [`setup`], [Executes all instructions in the IMU.],
    [`loop`], [Does nothing]
  ),
  caption: [Purposes of each function in the Arduino program]
)

```cpp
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
```

=== CPU

The CPU can be broken down into two components. The arithmetic logic unit (ALU) performs some operation on two operands, $A$ and $B$, to produce $C$. The control unit determines the operation to be performed by the ALU.

==== Control Unit

The control unit takes a $4$ bit opcode to select between $7$ operations. Only the last $3$ least significant bits determine this operation. The control unit translates these bits into control signals that determine how the ALU processes its inputs. Four control signals are produced, which are computed as:

#figure(
  table(
    columns: 3,
    align: (center + horizon),
    stroke: (x: none),
    table.header("Signal", "Expression",  "Description"),
    $sans("sub")$, $S_1 xor S_0$, [Negates input $B$ when 1],
    $sans("zero")_A$, $S_2 S_0$, [Sends 0 instead of $A$ into the ALU when 1],
    [$M_0$], $S_2 + S'_0$, [Control Bit 0],
    [$M_1$], $S_2 + S_1 S_0$, [Control Bit 1],
  ),
  caption: [Control Unit Signal Expressions and Descriptions]
)

The expressions for each of these control signals were derived using K-maps; these are shown in @control-unit.

The control bits $M_0$ and $M_1$ are used to choose between 4 kinds of operations in the 4-bit ALU:
#figure(
  table(
    columns: 2,
    align: (center + horizon),
    stroke: (x: none),
    table.header($M_1 M_0$, [Output OP $(S_2 S_1 S_0)$]),

    [$00$], [NOT $(001)$],
    [$01$], [OR $(010)$],
    [$10$], [AND $(011)$],
    [$11$], [ADD/NEG/SUB $(1 X X)$]
  ),
  caption: [List of operations performed given $M_1 M_0$]
) <table-selector>

Addition, negation, and subtraction can all be handled by manipulating inputs $A$ and $B$ then placing them in an adder. The logic for these operations is explained in the 1-bit ALU section.

==== 1-bit ALU

Each $1$-bit ALU has the following inputs:
- $a$ and $b$, the input bits from $A$ and $B$;
- $c_"in"$, the carry-in;
- $sans("sub")$, $sans("zero")_A$, $M_1$, and $M_0$, the control bits from the control unit.

Each one has an output bit $r$ and a carry-out bit $c_"out"$.

The $1$-bit ALU is designed using the idea that the bitwise NOT, OR, and AND operations could be done bit per bit, while ADD, NEG, and SUB could be done using a single full adder. In particular,
$
  A - B = A + B' + 1,
$
and
$
  -B = B' + 1,
$
where $B'$ denotes the bitwise complement of $B$.

If the operation is bitwise (i.e., one of bitwise NOT, OR, and AND), then we have the following.

#figure(
  table(
    columns: 2,
    align: (center + horizon),
    stroke: (x: none),
    table.header([Operation], [Expression]),
    [NOP], [$r$],
    [NOT], [$b'$],
    [OR], [$a + b$],
    [AND], [$a b$]
  ),
  caption: [List of Bitwise Operation Outputs]
)

We don't care about the output $c_"out"$ in this case.

Otherwise, suppose the operation is ADD, NEG, or SUB. Let $c_0$ be the carry-in of the first $1$-bit ALU in the chain, and let $x$ and $y$ be the effective addends of the adder. We have the following.

#figure(
  table(
    columns: 8,
    align: (center + horizon),
    stroke: (x: none),
    table.header([OP $(S_2 S_1 S_0)$], [$sans("zero")_A$], [$sans("sub")$], [$x$], [$y$], [$c_0$], [$r$], [$c_"out"$]),
    [ADD $(100)$], [$0$], [$0$], [$a$], [$b$], [$0$], table.cell(rowspan: 3)[$x xor y xor c_"in"$], table.cell(rowspan: 3)[$x y + c_"in" (x xor y)$],
    [NEG $(101)$], [$1$], [$1$], [$0$], [$b'$], [$1$],
    [SUB $(110)$], [$0$], [$1$], [$a$], [$b'$], [$1$],
  ),
  caption: [Calculation Details of 1XX Operations]
)
As can be seen in table 1.4, $r$ and $c_"out"$ can be calculated using the same expression for all three operations.

Note that all bitwise operations and the arithmetic sum are computed in parallel. A 4:1 multiplexer (constructed using three 2:1 multiplexers) returns the appropriate result using the control bits $M_1$ and $M_0$. The corresponding operations for all possible $M_1$ and $M_0$ are shown in @table-selector.

==== 4-bit ALU

For the first $1$-bit ALU in the chain, we have
- $a = A_0$,
- $b = B_0$,
- $c_"in" = sans("sub")$.

For all other $1$-bit ALUs, we have
- $a = A_i$,
- $b = B_i$,
and $c_"in"$ takes the $c_"out"$ value of the previous $1$-bit ALU. For all $1$-bit ALUs, we have
$
  x &= a dot sans("zero")'_A \
  y &= b xor sans("sub") \
  r &= x xor y xor c_"in" \
  c_"out" &= x y + c_"in" (x xor y). 
$

The expression for $x$ allows $A$ to be replaced by $0$ for negation, while the expression for $y$ complements $B$ when performing negation or subtraction.

==== Breadboard

The breadboard contains the control unit and the ALU, the hardware responsible for performing the logic and arithmetic operations. The $4$-bit ALU is made up of $4$ interconnected $1$-bit ALUs. The control unit produces the necessary signals for each $1$-bit ALU to properly compute its output.

The inputs $A$, $B$, and $O P$ are stored in two 8-bit SIPO registers. These inputs and the output $C$ are shown using LEDs.

#comment[Breadboard photo here]

This design makes the ALU component easy to scale up. We can simply add as many $1$-bit ALUs as needed.

== Testing

=== Logisim Circuit

We verified the ALU's correctness using Logisim Evolution's "Test Vector" function. We generated the test file using the following Python program.

```py 
MASK = 0b1111
def alu(a, b, op):
    if op == 0b001:
      return (~b) & MASK
    if op == 0b010:
      return (a | b) & MASK
    if op == 0b011:
      return (a & b) & MASK
    if op == 0b100:
      return (a + b) & MASK
    if op == 0b101:
      return (-b) & MASK
    if op == 0b110:
      return (a - b) & MASK

with open("alu_tests.txt", "w") as f:
    f.write("A[4] B[4] OP[4] C[4]\n")
    for op in range(0b001, 0b111):
        for a in range(16):
            for b in range(16):
                f.write(f"{a:04b} {b:04b} {op:04b} {alu(a, b, op):04b}\n")
```

The output for every possible input for all relevant operations is computed. All outputs are masked with $1111_2$ to ensure that the output contains at most the lowest $4$ bits. Then, these are written to a file so that we could use Logisim to test the circuit against these test cases. The circuit passed all tests generated.

=== Physical Circuit

We verified the correctness of the circuit by running many sample IMUs, verifying the result shown for each calculation, and ensuring the resulting DMU printed on the Serial Monitor was correct.

= Fuller CS20 Machine (Pt.2)

== Memory Units

Using subcomponents, an 8 x 32 memory unit is implemented first, then expanded to 64 x 32 and finally expanded to a 512 x 32 memory unit, as required. 

The initial 8 x 32 memory unit is implemented with D flip-flops using a 3-bit address. Using 1:8 demultiplexers, the address (as selector bits) directs the clock signal on the appropriate row, corresponding to a row. Similarly, using 32 8:1 multiplexers, the address directs which row is sent to the 32-bit output line. Read and write flags are also implemented. $mono("read")$ controls whether $mono("data_out")$ outputs the row's contents or just 0 while $mono("write")$ controls if the $mono("clock")$ signal is propagated to the D flip-flops or not. 

The expanded 64 x 32 memory unit and 512 x 32 memory unit are implemented similarly to each other. For both, it takes 8 smaller memory units, and it uses 3 of the most significant address bits to "choose" which smaller memory unit is used. The "choosing" is done by enabling the write or read flags of the smaller memory unit depending on the bigger memory unit's flags. Finally, it directs the rest of the address bits to the smaller memory unit address.   

#comment("insert images maybe")

== 'Fuller' Central Processing Unit (CPU) 

=== Control

The control unit produces more control bits to handle the new functionalities. These control bit outputs and their purposes are shown below.

#figure(
  table(
    columns: 3,
    align: (center + horizon),
    stroke: (x: none),
    table.header("Signal", "Expression",  "Description"),
    $sans("sub")$, $S_1 xor S_0$, [Negates input $B$ when 1],
    $sans("zero")_A$, $S_2 S_0$, [Sends 0 instead of $A$ into the ALU when 1],
    [$M_0$], $S_2 + S'_0$, [Control Bit 0],
    [$M_1$], $S_2 + S_1 S_0$, [Control Bit 1],
    [$sans("write")$], [$S'_4 (S_2 xor S_1)' (S_1 xor S_0)'$], [CPU should write to DMU if and only if $sans("write")$ = 1],
    [$sans("jez")$], [$S_4 S'_3 S'_2 S'_1 S'_0$], [$sans("jez") = 1$ if and only if operation is JEZ],
    [$sans("use_imu")$], [$S_3$], [$sans("use_imu") = 1$ if and only if the operand $B$ is the 8-bit input in the instruction word]
  ),
  caption: [Control Unit Signal Expressions and Descriptions]
)

=== 32-bit Arithmetic Logic Unit (ALU)

The inputs and outputs of the involved subcircuits for the 32-bit ALU are shown below.

#figure(
  table(
    columns: 3,
    align: (center + horizon),
    table.header([Circuit], [Inputs], [Outputs]),
    [CTRL5], [$O P$ -- 5-bit opcode], [$sans("sub")$, $sans("zero")_A$, $M_0$, $M_1$, $sans("write")$, $sans("jez")$, $sans("use_imu")$],
    [ALU1], [$a$ -- input bit \ $b$ -- input bit \ $c_"in"$ -- carry in for adder operations \ $sans("sub")$, $sans("zero")_A$, $M_0$, $M_1$ -- control bits], [$r$ -- output bit \ $c_"out"$ -- carry out for adder operations],
    [ALU8], [$A$ -- 8-bit input operand \ $B$ -- 8-bit input operand \ $c_"in"$ -- carry in for adder operations \ $sans("sub")$, $sans("zero")_A$, $M_0$, $M_1$ -- control bits], [$r$ -- 8-bit output \ $c_"out"$ -- carry out for adder operations],
    [ALU32], [$A$ -- 32-bit input operand \ $B$ -- 32-bit input operand \ $sans("sub")$, $sans("zero")_A$, $M_0$, $M_1$ -- control bits], [$C$ -- 32-bit output]
  ),
  caption: [32-bit ALU Subcircuits]
)

The control signals $sans("sub")$, $sans("zero")_A$, $M_0$, $M_1$ are shared by all ALU subcircuits and are computed once by the control unit CTRL5.

The 32-bit ALU (ALU32) is responsible for performing the arithmetic and bitwise operations required by the CPU. It is constructed using four $8$-bit ALUs (ALU8), each of which consists of eight interconnected 1-bit ALUs (ALU1), resulting in a total of $32$ individual ALU slices.

ALU32 receives the first operand $A$, the second operand $B$, and the control bits $sans("sub")$, $sans("zero")_A$, $M_1$, and $M_0$. Splitters divide the two operands into four $8$-bit sections, which are processed by the four ALU8s. Within each ALU8, the 8-bit inputs are further split into individual bits for the ALU1s.

Each ALU1 can perform bitwise NOT, bitwise OR, bitwise AND, addition, negation, and subtraction. Like in part 1, the operations addition, negation, and subtraction are performed using a single full adder, since
$
  A - B = A + B' + 1
$
and
$
  -B = B' + 1.
$
Before entering the adder, the input operands $a$ and $b$ are transformed using the control bits. Specifically, the effective addends are given by
$
  x := a dot sans("zero")'_A
$
and
$
  y := b xor sans("sub").
$

The resulting bitwise operations and arithmetic sum are computed in parallel, and a 4:1 multiplexer returns the appropriate result according to the selector bits $M_1 M_0$. The selection is the same as the selection for the 4-bit ALU of part 1; it is shown in @table-selector. Note that the carry-out is only relevant for arithmetic operations and is not used when performing the bitwise operations.

Within each ALU8, the 32 ALU1 subcircuits are connected so that the carry out of an ALU1 is the carry in of the next ALU1. This allows carries to propagate from the LSB to the MSB. The carry out of the last ALU1 is then the output $c_"out"$ of the ALU8.

Within ALU32, the ALU8s are connected in the same way. The carry out of an ALU8 is the carry in of the next ALU8, which allows arithmetic operations to be done correctly.

The carry in of the first ALU1 is determined by the control bit $sans("sub")$. During addition, the carry in is $0$, while during negation and subtraction, the carry in is $1$. This carry in is the additional $+1$ required by Equations $(2.1)$ and $(2.2)$.

Finally, the 8-bit outputs of the four ALU8s are recombined using splitters to form the 32-bit output $C$ of the ALU32.

== Auxillary Components

These are subcomponents that help with directing data from the memory units into the CPU and vise-versa.
1. Program Counter (PC) is a 9-bit presettable counter that tracks the address of the instruction to be loaded. This either increments by 1 at the end of every instruction execution or is set to a specific address indicated by a JEZ instruction.  
2. Current Instruction Register (CIR) is a 9-bit parallel-in parallel-out (PIPO) register stores the current instruction word depending on the address indicated in the Program Counter
3. Operand Registers (OP1 & OP2) are 32-bit PIPO registers that store the current operands based on the current instruction.
4. Step Counter (SC) is a 2-bit synchronous counter that tracks the current step of the processing cycle. This component increments on a *falling edge* as opposed to others. This is relevant in @Timing.
These counters and registers are custom subcomponents made using D flip-flops and logic gates. Other auxillary components include multiplexers and demultiplexers of varying sizes made using 2:1 multiplexers, 1:2 demultiplexers, and logic gates.

== Timing <Timing>
To process a single instruction the CPU takes 4 clock cycles to fully execute the Fetch-Decode-Execute-Store instruction cycle.

Cycle 1
- Rising: $"IW"="CIR"[8:0] <- "IMU"["PC"[8:0]]$
- Falling: $"SC" <- 00_2$
Cycle 2
- Rising: $"OP1" <- "DMU"["IW"[17:9]]$
- Falling: $"SC" <- 01_2$
Cycle 3:
- Rising: $"OP2" <- "DMU"["IW"[8:0]]$ ; $"ALU32"$ should have an output
- Falling: $"SC" <- 10_2$
Cycle 4:
- Rising: $"DMU"["IW"[26:18]] <- "ALU32 OUT"$ if $mono("write")=1$; $"PC" <- "IW"[26:18]$ if JEZ and valid ; otherwise, $"PC" <- "PC" + 1_2$
- Falling: $"SC" <- 11_2$
It is important to note that fetch finishes on the third cycle, and since the ALU and control components are combinational circuits, decode and execute also finishes on the third cycle. Store adequately finishes on the fourth cycle and the next instruction will be loaded on the next. It is important to note that the reason for four different cycles is that it is impossible to access the DMU in one single cycle. 

#comment("need diagram for this i think")

== Loader and Reader <loadandreader>
While not necessary for the project, it provides an ample way to demonstrate how the CPU works and to *test* if it actually works (@testing). To load instructions and data, the $mono("load")$ flag must be set to 1. Per clock cycle, the target address ($i$) is incremented by $1_2$ starting from $0_2$ until the user stops loading onto the memory units. Before incrementing, $"IMU"[i] <- mono("IMU_load")$ and $"DMU"[i] <- mono("DMU_load")$. Similarly, to read data from the DMU, the $mono("read")$ flag must be set to 1. Per clock cycle, the target address again starts from $0_2$ and increments. At the same time, $mono("result") <- "DMU"[i]$.

The implementation of a loader and reader requires additional multiplexers to adequately choose the correct address within the memory units as well as 9-bit counters to keep track of the target address.

== Testing <testing>

=== Assembler

An assembler script is provided, which takes a script file (in plain .txt format) and generates test vectors for the circuit.

#figure(
  table(
    columns: 2,
    align: left,
    stroke: (x: none),
    table.header([Line], [Equivalent Expression]),
    [$mono("SET A TO X")$], [$"DMU"[A]<-X$],
    [$mono("OPER X Y TO A")$], [$"DMU"[A]<-"DMU"[X]* "DMU"[Y]$],
    [$mono("OPER X RAW Y TO A")$], [$"DMU"[A]<-"DMU"[X]* Y$],
    [$mono("JEZ TO A IF Y")$], [$"PC"<-"IMU"[A] "IF" "DMU"[Y] = 0 "ELSE" "PC"+1$]
  ),
  caption: [Format for assembler scripts]
)

=== Test Vectors
A test vector for the CPU uses the input pins $mono("IMU_load, DMU_load, load, read,")$ and $mono("CLK")$ and the output pin $mono("result")$. The test vector is divided into three phases: load, process, and read. The load phase loads the  appropriate instructions and data while the read phase reads the DMU as discussed in @loadandreader. The process phase processes the loaded instructions and data as discussed in @Timing. It is important to note that the $mono("CLK")$ signal must be set to 0 before resetting or setting the $mono("load")$ and $mono("read")$ input pins.
= Appendix

== K-maps for Control Unit <control-unit>

Given the opcode $S_2 S_1 S_0$, the corresponding selector bits $M_1$ and $M_0$ are given by Table 1.2.

We have the following K-maps.

#figure(
  table(
    columns: 5,
    align: (center + horizon),
    stroke: (x: none),
    table.header([$S_2 \\ S_1 S_0$], [$00$], [$01$], [$11$], [$10$]),
    [$0$], [$X$], [$0$], [$1$], [$0$],
    [$1$], [$1$], [$1$], [$X$], [$1$]
  ),
  caption: [ K-map for $M_1$]
)

#figure(
  table(
    columns: 5,
    align: (center + horizon),
    stroke: (x: none),
    table.header([$S_2 \\ S_1 S_0$], [$00$], [$01$], [$11$], [$10$]),
    [$0$], [$X$], [$0$], [$0$], [$1$],
    [$1$], [$1$], [$1$], [$X$], [$1$]
  ),
  caption: [ K-map for $M_0$]
)

Thus, $M_1 = S_2 + S_1 S_0$ and $M_0 = S_2 + S'_0$. These hold for the control units of both parts.

/*=========================|
|      END OF CONTENT      |
|=========================*/

// Display list of figures, tables, and listings.
#pagebreak(weak: true)
#list-of-figures()
#list-of-tables()
#list-of-listings()