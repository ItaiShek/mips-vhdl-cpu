# Never reaches the end marker
        addi $t0, $zero, 1
spin:   add  $t1, $t1, $t0
        beq  $zero, $zero, spin
