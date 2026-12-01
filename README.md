# gof

`gof` is a shell command correction tool written in Go. After a command fails, run
`gof`, review the suggested fix and press Enter to apply it.

This repository carries the Windows builds and the Windows Package Manager
(winget) manifests for the tool. The upstream source project is
[leafevans/go-fuck](https://github.com/leafevans/go-fuck); `gof` packages the same
binary under a short, neutral command name for the Windows package manager.

## Install

```powershell
winget install leafevans.gof
```

Or download `gof_<version>_windows_amd64.zip` or `gof_<version>_windows_arm64.zip`
from the [releases page](https://github.com/leafevans/gof/releases), unpack it and
put `gof.exe` on your `PATH`.

## License

MIT. See [LICENSE](LICENSE).
