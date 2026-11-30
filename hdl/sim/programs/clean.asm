# Run after another program: a new load must start with cleared registers and data memory
        lw   $t1, 0($zero)
        lw   $t2, 252($zero)
        add  $t3, $t0, $t1
        add  $t3, $t3, $t2
        add  $t3, $t3, $s5
        addi $s0, $t3, 3

# expect $s0 = 3
