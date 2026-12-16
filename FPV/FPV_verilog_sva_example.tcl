# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright 
#  laws of the United States.
# ----------------------------------------

# Analyze design under verification files
set RTL_PATH ../design
set PROP_PATH ../properties

analyze -sv \
  ${RTL_PATH}/alu.v \
  ${RTL_PATH}/fx2fp.v \
  ${RTL_PATH}/imem.v \
  ${RTL_PATH}/dmem.v

# Analyze property files
analyze -sv \
  ${PROP_PATH}/v_fx2fp.sva \
  ${PROP_PATH}/v_alu.sva \
  ${PROP_PATH}/v_imem.sva \
  ${PROP_PATH}/v_cmem.sva \
  ${PROP_PATH}/bindings.sva
  
# Elaborate design and properties
elaborate -top alu -bbox_mul 64

# Set up Clocks and Resets
clock clk2
reset ~rstn

# Get design information to check general complexity
get_design_info

# Prove properties
prove -all

# Report proof results
report

