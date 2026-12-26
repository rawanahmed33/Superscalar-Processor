# Required program descriptions

1. 12-instruction mixed integer/FP dependency test: include independent operations and explicit RAW dependencies across integer and FP registers.
2. 8-instruction renaming test: include WAW and WAR hazards on the same architectural destination/source registers.
3. Bubble-sort inner loop.
4. Array loop `x[i] = x[i] + s`, with at least 64 elements; run plain and unrolled by 2 and 4.

Write the actual instruction encodings/program files to this folder and run them on each policy. Do not report estimated cycle counts as measured results.
