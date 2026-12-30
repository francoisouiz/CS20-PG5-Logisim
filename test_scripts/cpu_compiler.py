"""
TAKES A SCRIPT .txt FILE
* FORMAT:
SET X TO Y        || DMU[X] := Y 
OPR X Y TO Z      || DMU[Z] := DMU[X] OPR DMU[Y]
OPR X RAW Y TO Z  || DMU[Z] := DMU[X] OPR Y
JEZ TO X IF Y     || PC := IMU[X] IF DMU[Y] == 0 ELSE PC + 1 
"""
KEYWORDS = {
    "SET", "TO", "NOT", "OR", "AND", "ADD", "NEG", "SUB", "JEZ", "RAW", "IF", "TO"
}
OPS = {
    "NOP" : 0,
    "NOT" : 1 << 27, 
    "OR"  : 2 << 27, 
    "AND" : 3 << 27, 
    "ADD" : 4 << 27, 
    "NEG" : 5 << 27, 
    "SUB" : 6 << 27, 
    "JEZ" : 1 << 31,
}
MASK = 0xFFFFFFFF

def compute(a, b, op_name):
    if op_name == "NOT":
        return (~b) & MASK
    elif op_name == "OR":
        return (a | b) & MASK
    elif op_name == "AND":
        return (a & b) & MASK
    elif op_name == "ADD":
        return (a + b) & MASK
    elif op_name == "NEG":
        return (-b) & MASK
    elif op_name == "SUB":
        return (a - b) & MASK
    raise ValueError(f"went wrong")

def parse():
    imu, dmu, exp = [0] * 512, [0] * 512, [0] * 512
    max_lines = 0
    script_name = input("SCRIPT NAME [<sc>.txt]: ")
    if not script_name:
        script_name = "default.txt"
    with open(script_name, "r") as f:
        skip_until = -1
        i = 0
        for line in f:
            t = line.split()
            
            n = len(t)
            
            if n == 4 and t[0] == "SET" and t[1].isdecimal() and t[2] == "TO" and t[3].isdecimal():
                # SET X TO Y
                x, y = int(t[1]), int(t[3])
                dmu[x] = y
                max_lines = max(x, max_lines)
                exp[x] = y
            elif n == 5 and t[0] == "JEZ" and t[1] == "TO" and t[2].isdecimal() and t[3] == "IF" and t[4].isdecimal():
                # JEZ TO X IF Y
                x, y = int(t[2]), int(t[4])
                imu[i] += OPS["JEZ"] + (x << 18) + (y << 9)
                max_lines = max(x, y, max_lines)
                i += 1
                if exp[y] == 0:
                    skip_until = x
            elif n == 5 and t[0] in OPS and t[1].isdecimal() and t[2].isdecimal() and t[3] == "TO" and t[4].isdecimal():
                # OPR X Y TO Z
                x, y, z = int(t[1]), int(t[2]), int(t[4])
                imu[i] += OPS[t[0]] + (z << 18) + (x << 9) + y  
                max_lines = max(z, i, max_lines)
                if i >= skip_until:
                    exp[z] = compute(exp[x], exp[y], t[0])
                i += 1
            elif n == 6 and t[0] in OPS and t[1].isdecimal() and t[2] == "RAW" and t[3].isdecimal() and t[4] =="TO" and t[5].isdecimal():
                # OPR X RAW Y TO Z
                x, y, z = int(t[1]), int(t[2]), int(t[4])
                imu[i] += OPS[t[0]] + (1 << 30) + (z << 18) + (x << 9) + y
                max_lines = max(z, i, max_lines)
                if i >= skip_until:
                    exp[z] = compute(exp[x], y, t[0])
                i += 1
            else:
                raise ValueError(f"Invalid Format! Line {i}, received: {line}")

    return imu, dmu, exp, script_name, max_lines

def compile():
    imu, dmu, exp, script_name, max = parse()
    MAX = max + 1
    j = 1
    lines = []
    lines.append("<set>\t<seq>\tCLK\tload\tread\tDMU_load[32]\tIMU_load[32]\tresult[32]")
    # loading operation
    for i in range(MAX):
        lines.append(f"1\t{j}\t0\t1\t0\t0x{dmu[i]:08x}\t0x{imu[i]:08x}\t0x{0:08x}")
        j += 1
        lines.append(f"1\t{j}\t1\t1\t0\t0x{dmu[i]:08x}\t0x{imu[i]:08x}\t0x{0:08x}")
        j += 1
    lines.append(f"1\t{j}\t0\t1\t0\t0x{0:08x}\t0x{0:08x}\t0x{0:08x}")
    j += 1

    # processing operation
    for _ in range(MAX * 4):
        lines.append(f"1\t{j}\t0\t0\t0\t0x{0:08x}\t0x{0:08x}\t0x{0:08x}")
        j += 1
        lines.append(f"1\t{j}\t1\t0\t0\t0x{0:08x}\t0x{0:08x}\t0x{0:08x}")
        j += 1
    lines.append(f"1\t{j}\t0\t0\t0\t0x{0:08x}\t0x{0:08x}\t0x{0:08x}")
    j += 1

    # reading operation
    for i in range(MAX):
        lines.append(f"1\t{j}\t0\t0\t1\t0x{0:08x}\t0x{0:08x}\t0x{exp[i]:08x}")
        j += 1
        lines.append(f"1\t{j}\t1\t0\t1\t0x{0:08x}\t0x{0:08x}\t0x{exp[i]:08x}")
        j += 1

    script_name = script_name.removesuffix(".txt")
    with open(f"{script_name}_cases.txt", "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"made {script_name}_cases.txt!")

if __name__ == "__main__":
    compile()

    

    

            


