# Sources in compilation order, one per line: <library> <path>
# (paths relative to the repository root).

# gates_lib: logic gate library
gates_lib rtl/lib/gates/gates_pkg.vhd
gates_lib rtl/lib/gates/gate_and2.vhd
gates_lib rtl/lib/gates/gate_or2.vhd
gates_lib rtl/lib/gates/gate_xor2.vhd
gates_lib rtl/lib/gates/gate_inv.vhd
gates_lib rtl/lib/gates/and_n.vhd
gates_lib rtl/lib/gates/or_n.vhd
gates_lib rtl/lib/gates/xor_n.vhd
gates_lib rtl/lib/gates/nand_n.vhd
gates_lib rtl/lib/gates/nor_n.vhd
gates_lib rtl/lib/gates/xnor_n.vhd

# Core packages
work rtl/pkg/rv_pkg.vhd

# Testbenches
work tb/unit/tb_gates_n.vhd
