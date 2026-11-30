# Loops, taken/not taken branches, flushing, numeric offsets, branch on a loaded value
        addi $t0, $zero, 5
        addi $t1, $zero, 0
loop:   add  $t1, $t1, $t0
        addi $t0, $t0, -1
        beq  $t0, $zero, out
        beq  $zero, $zero, loop
out:    addi $s0, $zero, 1
        beq  $s0, $zero, bad        # not taken
        beq  $zero, $zero, skip     # the next three must be flushed
        addi $s1, $zero, 99
        addi $s1, $zero, 98
        addi $s1, $zero, 97
skip:   addi $s2, $zero, 2
        beq  $zero, $zero, 1
        addi $s3, $zero, 55
        addi $s4, $zero, 4
        lw   $t2, 0($zero)
        beq  $t2, $zero, end        # load-use stall before the compare
        addi $s5, $zero, 66
bad:    addi $s6, $zero, 77
end:    addi $s7, $zero, 7
        beq  $s7, $s7, 0            # taken branch as the last instruction

# expect $t1 = 15
# expect $s0 = 1
# expect $s2 = 2
# expect $s4 = 4
# expect $s7 = 7
