-- Host: QEMU/KVM virtual machine (virtio-gpu + virgl).
local safe = require("modules/safe")

safe.config({
    -- The virtual GPU has no hardware cursor; without this the cursor disappears.
    cursor = { no_hardware_cursors = true },
    -- Keep the VM responsive: fewer blur passes.
    decoration = { blur = { passes = 1 } },
})
