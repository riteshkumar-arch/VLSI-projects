#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")/.."

mkdir -p simulation logs

echo "================================"
echo " SYNCHRONOUS FIFO PROJECT"
echo "================================"

echo "Step 1: Compiling Verilog..."

iverilog -g2012 -Wall \
    -s tb_sync_fifo \
    -o simulation/fifo_sim \
    rtl/sync_fifo.v \
    testbench/tb_sync_fifo.sv

echo "Compilation successful!"

echo "Step 2: Running simulation..."

vvp simulation/fifo_sim | tee logs/simulation.log

echo "Step 3: Running Verilator lint..."

verilator --lint-only -Wall -Wno-fatal \
    rtl/sync_fifo.v \
    2>&1 | tee logs/verilator_lint.log

echo "================================"
echo " PROJECT EXECUTION COMPLETED"
echo "================================"


