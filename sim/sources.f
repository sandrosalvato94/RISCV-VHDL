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

# base_lib: flip-flops, multiplexers, decoder, comparator, adders (uses gates_lib)
base_lib rtl/lib/base/mux2.vhd
base_lib rtl/lib/base/mux2_n.vhd
base_lib rtl/lib/base/mux_n.vhd
base_lib rtl/lib/base/ff_d.vhd
base_lib rtl/lib/base/reg_n.vhd
base_lib rtl/lib/base/rst_sync.vhd
base_lib rtl/lib/base/decoder_n.vhd
base_lib rtl/lib/base/eq_n.vhd
base_lib rtl/lib/base/half_adder.vhd
base_lib rtl/lib/base/full_adder.vhd
base_lib rtl/lib/base/rca_n.vhd

# Core packages
work rtl/pkg/rv_pkg.vhd

# Testbenches
work tb/unit/tb_gates_n.vhd
work tb/unit/tb_muxes.vhd
work tb/unit/tb_regs.vhd
work tb/unit/tb_rst_sync.vhd
work tb/unit/tb_decoder.vhd
work tb/unit/tb_eq.vhd
work tb/unit/tb_adders.vhd
