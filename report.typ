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
  date: datetime(year: 2025, month: 12, day: 27),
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

#comment[I guess we put the part 2 stuff here]

==== Arduino

#comment[CONTENT TBA]

=== CPU

The CPU can be broken down into two components. The arithmetic logic unit (ALU) performs some operation on two operands, $A$ and $B$, to produce $C$. The control unit determines the operation to be performed by the ALU.

==== Control Unit

The control unit takes a $4$ bit opcode to select between $7$ operations. Only the last $3$ least significant bits determine this operation. The control unit translates these bits into control signals that determine how the ALU processes its inputs. Four control signals are produced, which are computed as:

#figure(
  table(
    columns: 3,
    align: center,
    stroke: (x: none),
    table.header("Signal", "Expression",  "Description"),
    $sans("sub")$, $S_1 xor S_0$, [Negates input $B$ when 1],
    $sans("zero"_A)$, $S_2 S_0$, [Sends 0 instead of $A$ into the ALU when 1],
    [$M_0$], $S_2 + S_1 S'_0$, [Control Bit 0],
    [$M_1$], $S_2 + S_1 S_0$, [Control Bit 1],
  ),
  caption: [Control Unit Signal Expressions and Descriptions]
)

The expressions for each of these control signals were derived using K-maps.
#comment[I'm thinking that we can put all of our K-maps in an appendix or something]

The control bits $M_0$ and $M_1$ are used to choose between 4 kinds of operations:
#figure(
  table(
    columns: 2,
    align: center,
    stroke: (x: none),
    table.header($M_1 M_0$, [Output OP $(S_2 S_1 S_0)$]),

    [$00$], [NOT $(001)$],
    [$01$], [OR $(010)$],
    [$10$], [AND $(011)$],
    [$11$], [ADD/NEG/SUB $(1 X X)$]
  ),
  caption: [List of operations performed given $M_1 M_0$]
)

Addition, negation, and subtraction can all be handled by manipulating inputs $A$ and $B$ then placing them in an adder. The logic for these operations is explained in the 1-bit ALU section.

==== 1-bit ALU

Each $1$-bit ALU has the following inputs:
- $a$ and $b$, the input bits from $A$ and $B$;
- $c_"in"$, the carry-in;
- $sans("sub")$, $sans("zero"_A)$, $M_1$, and $M_0$, the control bits from the control unit.

Each one has an output bit $r$ and a carry-out bit $c_"out"$.

The $1$-bit ALU is designed using the idea that the bitwise NOT, OR, and AND operations could be done bit per bit, while ADD, NEG, and SUB could be done using a single adder. In particular,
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
    align: center,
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
    table.header([OP $(S_2 S_1 S_0)$], [$sans("zero_A")$], [$sans("sub")$], [$x$], [$y$], [$c_0$], [$r$], [$c_"out"$]),
    [ADD $(100)$], [$0$], [$0$], [$a$], [$b$], [$0$], table.cell(rowspan: 3)[$x xor y xor c_"in"$], table.cell(rowspan: 3)[$x y + c_"in" (x xor y)$],
    [NEG $(101)$], [$1$], [$1$], [$0$], [$b'$], [$1$],
    [SUB $(110)$], [$0$], [$1$], [$a$], [$b'$], [$1$],
  ),
  caption: [Calculation Details of 1XX Operations]
)
As can be seen in table 1.4, $r$ and $c_"out"$ can be calculated using the same expression for all three operations.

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
  x &= a dot sans("zero"_A)' \
  y &= b xor sans("sub") \
  r &= x xor y xor c_"in" \
  c_"out" &= x y + c_"in" (x xor y). 
$

==== Breadboard

The breadboard contains the control unit and the ALU, the hardware responsible for performing the logic and arithmetic operations. The $4$-bit ALU is made up of $4$ interconnected $1$-bit ALUs. The control unit produces the necessary signals for each $1$-bit ALU to properly compute its output.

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

= Fuller CS20 Machine (Pt.2)

== Memory Units

Using subcomponents, an 8 x 32 memory unit is implemented first, then expanded to 64 x 32 and finally expanded to a 512 x 32 memory unit, as required. 

The initial 8 x 32 memory unit is implemented with D flip-flops using a 3-bit address. Using 1:8 demultiplexers, the address (as selector bits) directs the clock signal on the appropriate row, corresponding to a row. Similarly, using 32 8:1 multiplexers, the address directs which row is sent to the 32-bit output line. Read and write flags are also implemented. $mono("read")$ controls whether $mono("data_out")$ outputs the row's contents or just 0 while $mono("write")$ controls if the $mono("clock")$ signal is propagated to the D flip-flops or not. 

The expanded 64 x 32 memory unit and 512 x 32 memory unit are implemented similarly to each other. For both, it takes 8 smaller memory units, and it uses 3 of the most significant address bits to "choose" which smaller memory unit is used. The "choosing" is done by enabling the write or read flags of the smaller memory unit depending on the bigger memory unit's flags. Finally, it directs the rest of the address bits to the smaller memory unit address.   

#comment("insert images maybe")

== 'Fuller' Central Processing Unit (CPU) 

=== 32-bit Arithmetic Logic Unit (ALU)

#comment("TODO")

=== Control

#comment("TODO")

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

== Control Unit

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

Thus, $M_1 = S_2 + S_1 S_0$ and $M_0 = S_2 + S'_0$.

/*=========================|
|      END OF CONTENT      |
|=========================*/

// Display list of figures, tables, and listings.
#pagebreak(weak: true)
#list-of-figures()
#list-of-tables()
#list-of-listings()