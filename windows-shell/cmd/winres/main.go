// Command winres writes the Alibodama Windows shell's icon, version information
// and application manifest into a .syso object linked by `go build`.
package main

import (
	"fmt"
	"os"
	"regexp"

	"github.com/tc-hib/winres"
	winversion "github.com/tc-hib/winres/version"
)

// version is the app's major.minor.patch from app/pubspec.yaml. The build
// scripts may pass it explicitly so the Windows file properties always
// match the name of the executable they produce.
func version() string {
	if len(os.Args) > 1 && os.Args[1] != "" {
		return os.Args[1]
	}
	data, err := os.ReadFile("../app/pubspec.yaml")
	if err == nil {
		match := regexp.MustCompile(`(?m)^version:\s*(\d+\.\d+\.\d+)`).FindSubmatch(data)
		if len(match) == 2 {
			return string(match[1])
		}
	}
	return "1.0.0"
}

func main() {
	file, err := os.Open("assets/app_icon.ico")
	if err != nil {
		panic(err)
	}
	icon, err := winres.LoadICO(file)
	file.Close()
	if err != nil {
		panic(err)
	}
	var rs winres.ResourceSet
	// The shell asks WebView2 for icon resource 1.
	if err := rs.SetIcon(winres.ID(1), icon); err != nil {
		panic(err)
	}
	var vi winversion.Info
	appVersion := version()
	vi.SetFileVersion(appVersion)
	vi.SetProductVersion(appVersion)
	for key, value := range map[string]string{
		winversion.ProductName:      "Alibodama",
		winversion.FileDescription:  "Alibodama private connection",
		winversion.OriginalFilename: "Alibodama.exe",
		winversion.InternalName:     "Alibodama",
		winversion.CompanyName:      "Alibodama",
		winversion.LegalCopyright:   "Copyright (c) 2026 Alibodama",
	} {
		if err := vi.Set(winversion.LangDefault, key, value); err != nil {
			panic(err)
		}
	}
	rs.SetVersionInfo(vi)
	rs.SetManifest(winres.AppManifest{
		ExecutionLevel: winres.AsInvoker,
		Compatibility:  winres.Win10AndAbove,
		DPIAwareness:   winres.DPIPerMonitorV2,
	})
	f, err := os.Create("rsrc_windows_amd64.syso")
	if err != nil {
		panic(err)
	}
	defer f.Close()
	if err := rs.WriteObject(f, winres.ArchAMD64); err != nil {
		panic(err)
	}
	fmt.Println("wrote rsrc_windows_amd64.syso")
}
