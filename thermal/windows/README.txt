clamchowder GpuMemLatency, Windows x64 build

Source: https://github.com/clamchowder/Microbenchmarks (folder GpuMemLatency), commit 83c4938c.
Built with zig cc (target x86_64-windows-gnu) and the OpenCL.lib shipped in that repository.
The source was not modified. Flags: -O2 -Wno-incompatible-pointer-types -Wno-int-conversion.
SHA-256 of GpuMemLatency_w64.exe: efdad9d774d8f6a4a7647f3663a572fa8c0bcfda04f30d524d69137896e07273

Usage: double-click run-localbw.bat (15 runs) or "run-localbw.bat 30" from cmd.
Single run: GpuMemLatency_w64.exe -platform 0 -device 0 -test localbw
The .cl files must stay in the same folder as the .exe.
