-- GPU: NVIDIA only (e.g. desktop with an RTX card).
-- Needs nvidia-open-dkms + nvidia_drm modeset=1 (install.sh sets both up).
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")

-- If the mouse cursor flickers or disappears, uncomment:
-- hl.config({ cursor = { no_hardware_cursors = true } })
