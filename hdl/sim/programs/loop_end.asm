# A taken backward branch as the last instruction. Without at least 3 trailing NOPs the
# end marker gets fetched while the branch is still in flight and the program stops early.
        addi $t0, $zero, 3
loop:   addi $t1, $t1, 1
        addi $t0, $t0, -1
        beq  $t0, $zero, done
        beq  $zero, $zero, loop
done:

# expect $t1 = 3
