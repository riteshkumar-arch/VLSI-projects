
#!/bin/bash

set -e

echo "======================================"
echo " SYNCHRONOUS FIFO REGRESSION TEST"
echo "======================================"

run_config() {
    NAME=$1
    WIDTH=$2
    DEPTH=$3
    ADDR=$4
    COUNT=$5

    echo ""
    echo "Running configuration $NAME"

    verilator --binary --timing --assert -Wall -Wno-fatal \
        --top-module tb_sync_fifo \
        -GDATA_WIDTH=$WIDTH \
        -GFIFO_DEPTH=$DEPTH \
        -GADDR_WIDTH=$ADDR \
        -GCOUNT_WIDTH=$COUNT \
        --Mdir simulation/$NAME \
        rtl/sync_fifo.v \
        testbench/fifo_sva.sv \
        testbench/fifo_coverage.sv \
        testbench/tb_sync_fifo.sv

    ./simulation/$NAME/Vtb_sync_fifo

    echo "Configuration $NAME PASSED"
}

run_config config_A 8 16 4 5
run_config config_B 16 16 4 5
run_config config_C 8 32 5 6
run_config config_D 32 64 6 7

echo ""
echo "======================================"
echo " ALL REGRESSION TESTS PASSED"
echo "======================================"
