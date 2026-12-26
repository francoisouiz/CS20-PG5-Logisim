from random import Random
import sys
input = lambda: sys.stdin.readline().strip()
import random

"""
* REMINDER FORMAT FOR TEST VECTORS IN LOGISIM EVO.

# comments are denoted with a hash
A B C D # the pins 
0 1 0 1 # the vectors
"""


MASK = 0xFFFFFFFF
OPS = [
    (0, 0, 1, "~B"),
    (0, 1, 0, "A|B"),
    (0, 1, 1, "A&B"),
    (1, 0, 0, "A+B"),
    (1, 0, 1, "-B"),
    (1, 1, 0, "A-B"),
]
EDGE_VALUES = [
    0x00000000, 
    0x00000001,
    0xFFFFFFFF,
    0x7FFFFFFF,
    0x80000000,
    0xAAAAAAAA,
    0x55555555,
    0x0000FFFF,
    0xFFFF0000,
    0x0F0F0F0F,
    0xF0F0F0F0,
    0x00000002,
    0xFFFFFFFE,
]

def control(s2, s1, s0):
    m1 = s2 | (s1 & s0)
    m0 = s2 | (s1 & (1 - s0))
    zero_a = s2 & s0
    sub = s1 ^ s0
    return sub, zero_a, m1, m0

def compute(a, b, op_name):
    if op_name == "~B":
        return (~b) & MASK
    elif op_name == "A|B":
        return (a | b) & MASK
    elif op_name == "A&B":
        return (a & b) & MASK
    elif op_name == "A+B":
        return (a + b) & MASK
    elif op_name == "-B":
        return (-b) & MASK
    elif op_name == "A-B":
        return (a - b) & MASK
    raise ValueError(f"went wrong")

def make_test_for_alu32(filename="alu_test_vectors.txt", total_random_per_op=1500, seed=42):
    rng = random.Random(seed)
    lines = []
    lines.append("A[32]\tB[32]\tsub\tzero_A\tM_1\tM_0\tC[32]")
    for s2, s1, s0, op_name in OPS:
        sub, zero_a, m1, m0 = control(s2, s1, s0)
        for a in EDGE_VALUES:
            for b in EDGE_VALUES:
                c = compute(a, b, op_name)
                lines.append(f"0x{a:08x}\t0x{b:08x}\t{sub}\t{zero_a}\t{m1}\t{m0}\t0x{c:08x}")
    for s2, s1, s0, op_name in OPS:
        sub, zero_a, m1, m0 = control(s2, s1, s0)
        for _ in range(total_random_per_op):
            a = rng.getrandbits(32)
            b = rng.getrandbits(32)
            c = compute(a, b, op_name)
            lines.append(f"0x{a:08x}\t0x{b:08x}\t{sub}\t{zero_a}\t{m1}\t{m0}\t0x{c:08x}")
    num_cases = len(lines) - 1
    with open(filename, "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"Wrote {num_cases} test cases to {filename}")

def make_test_for_mu():
    rng = Random()
    
    
    
    file = open("mu_test_vector.txt", "w")
    
    

def make_test_for_cpu():
    ...

if __name__ == "__main__":
    make_test_for_alu32(filename="output.txt", total_random_per_op=15000)