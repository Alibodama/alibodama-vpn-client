//go:build windows

package main

import (
	"errors"
	"fmt"
	"syscall"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
)

// Windows desktop windows are resizable by default. The shell also starts
// with the normal Windows title bar (minimize, maximize/restore, close) and
// supports borderless F11 fullscreen on the monitor that contains the window.
const (
	initialWindowWidth  = 1280
	initialWindowHeight = 760
	minimumWindowWidth  = 900
	minimumWindowHeight = 600
)

const (
	gwlStyle = int32(-16)

	wsPopup            = uint32(0x80000000)
	wsOverlappedWindow = uint32(0x00CF0000)
	wsThickFrame       = uint32(0x00040000)
	wsMinimizeBox      = uint32(0x00020000)
	wsMaximizeBox      = uint32(0x00010000)

	swRestore  = 9
	swMaximize = 3
	swMinimize = 6

	swpNoZOrder     = 0x0004
	swpNoActivate   = 0x0010
	swpFrameChanged = 0x0020

	monitorDefaultToPrimary = 1
	monitorDefaultToNearest = 2
)

type windowPoint struct {
	X int32
	Y int32
}

type windowRect struct {
	Left   int32
	Top    int32
	Right  int32
	Bottom int32
}

type windowPlacement struct {
	Length           uint32
	Flags            uint32
	ShowCmd          uint32
	PtMinPosition    windowPoint
	PtMaxPosition    windowPoint
	RcNormalPosition windowRect
}

type monitorInfo struct {
	CbSize    uint32
	RcMonitor windowRect
	RcWork    windowRect
	DwFlags   uint32
}

var (
	windowUser32 = syscall.NewLazyDLL("user32.dll")

	procGetWindowLongW     = windowUser32.NewProc("GetWindowLongW")
	procSetWindowLongW     = windowUser32.NewProc("SetWindowLongW")
	procGetWindowRect      = windowUser32.NewProc("GetWindowRect")
	procSetWindowPos       = windowUser32.NewProc("SetWindowPos")
	procGetWindowPlacement = windowUser32.NewProc("GetWindowPlacement")
	procMonitorFromWindow  = windowUser32.NewProc("MonitorFromWindow")
	procGetMonitorInfoW    = windowUser32.NewProc("GetMonitorInfoW")
	procShowWindowNative   = windowUser32.NewProc("ShowWindow")
	procIsZoomed           = windowUser32.NewProc("IsZoomed")
)

type windowController struct {
	hwnd       uintptr
	fullscreen bool
	style      uint32
	placement  windowPlacement
	maximized  bool
}

// configureWindow establishes ordinary desktop sizing and native Windows
// behavior before the page is shown. The webview library's HintNone is the
// resizable default-size mode; HintFixed is deliberately never used.
func configureWindow(w webview2.WebView) error {
	hwnd := uintptr(w.Window())
	if hwnd == 0 {
		return errors.New("native window handle is unavailable")
	}

	// Explicitly restore all standard frame buttons and the sizing border.
	style := currentWindowStyle(hwnd)
	style |= wsOverlappedWindow | wsThickFrame | wsMinimizeBox | wsMaximizeBox
	setWindowStyle(hwnd, style)

	w.SetSize(initialWindowWidth, initialWindowHeight, webview2.HintNone)
	fitWindowToWorkArea(hwnd)
	w.SetSize(minimumWindowWidth, minimumWindowHeight, webview2.HintMin)
	setWindowStyle(hwnd, style)

	controller := &windowController{hwnd: hwnd}
	if err := w.Bind("alamWindow", controller.handle); err != nil {
		return fmt.Errorf("bind window controls: %w", err)
	}

	// The old shell felt like a fixed phone. Open as a real desktop workspace;
	// the title bar's Restore button immediately returns to the fitted size.
	procShowWindowNative.Call(hwnd, swMaximize)
	logf("desktop window ready hwnd=%x size=%dx%d", hwnd, initialWindowWidth, initialWindowHeight)
	return nil
}

func currentWindowStyle(hwnd uintptr) uint32 {
	ret, _, _ := procGetWindowLongW.Call(hwnd, signedIndex(gwlStyle))
	return uint32(ret)
}

func setWindowStyle(hwnd uintptr, style uint32) {
	procSetWindowLongW.Call(hwnd, signedIndex(gwlStyle), uintptr(style))
}

// signedIndex converts a negative Win32 index to the 64-bit syscall argument.
func signedIndex(index int32) uintptr {
	return uintptr(index)
}

// fitWindowToWorkArea centers a useful restore size inside the work area,
// leaving room for the taskbar and avoiding negative/overflowing coordinates.
func fitWindowToWorkArea(hwnd uintptr) {
	var current windowRect
	ok, _, _ := procGetWindowRect.Call(hwnd, uintptr(unsafe.Pointer(&current)))
	if ok == 0 {
		return
	}
	work, okWork := workAreaForMonitor(hwnd, monitorDefaultToNearest)
	if !okWork {
		return
	}
	workW := work.Right - work.Left
	workH := work.Bottom - work.Top
	width := current.Right - current.Left
	height := current.Bottom - current.Top
	if width <= 0 {
		width = initialWindowWidth
	}
	if height <= 0 {
		height = initialWindowHeight
	}
	if workW > 40 && width > workW-32 {
		width = workW - 32
	}
	if workH > 40 && height > workH-32 {
		height = workH - 32
	}
	x := work.Left + (workW-width)/2
	y := work.Top + (workH-height)/2
	procSetWindowPos.Call(
		hwnd, 0,
		uintptr(int32(x)), uintptr(int32(y)),
		uintptr(int32(width)), uintptr(int32(height)),
		swpNoZOrder|swpNoActivate|swpFrameChanged,
	)
}

func workAreaForMonitor(hwnd uintptr, fallback uint32) (windowRect, bool) {
	monitor, _, _ := procMonitorFromWindow.Call(hwnd, uintptr(fallback))
	if monitor == 0 {
		return windowRect{}, false
	}
	info := monitorInfo{CbSize: uint32(unsafe.Sizeof(monitorInfo{}))}
	ok, _, _ := procGetMonitorInfoW.Call(monitor, uintptr(unsafe.Pointer(&info)))
	if ok == 0 {
		return windowRect{}, false
	}
	return info.RcWork, true
}

func (c *windowController) mode() string {
	if c.fullscreen {
		return "fullscreen"
	}
	zoomed, _, _ := procIsZoomed.Call(c.hwnd)
	if zoomed != 0 {
		return "maximized"
	}
	return "window"
}

func (c *windowController) handle(action string) (string, error) {
	switch action {
	case "state":
		return c.mode(), nil
	case "toggle-fullscreen":
		if c.fullscreen {
			c.leaveFullscreen()
		} else {
			c.enterFullscreen()
		}
	case "enter-fullscreen":
		if !c.fullscreen {
			c.enterFullscreen()
		}
	case "exit-fullscreen":
		if c.fullscreen {
			c.leaveFullscreen()
		}
	case "toggle-maximize":
		if c.fullscreen {
			c.leaveFullscreen()
		}
		zoomed, _, _ := procIsZoomed.Call(c.hwnd)
		if zoomed != 0 {
			procShowWindowNative.Call(c.hwnd, swRestore)
		} else {
			procShowWindowNative.Call(c.hwnd, swMaximize)
		}
	case "maximize":
		if c.fullscreen {
			c.leaveFullscreen()
		}
		procShowWindowNative.Call(c.hwnd, swMaximize)
	case "restore":
		if c.fullscreen {
			c.leaveFullscreen()
		}
		procShowWindowNative.Call(c.hwnd, swRestore)
	case "minimize":
		procShowWindowNative.Call(c.hwnd, swMinimize)
	default:
		return "", fmt.Errorf("unknown window action %q", action)
	}
	return c.mode(), nil
}

func (c *windowController) enterFullscreen() {
	placement := windowPlacement{Length: uint32(unsafe.Sizeof(windowPlacement{}))}
	ok, _, _ := procGetWindowPlacement.Call(c.hwnd, uintptr(unsafe.Pointer(&placement)))
	if ok == 0 {
		return
	}
	monitor, _, _ := procMonitorFromWindow.Call(c.hwnd, monitorDefaultToNearest)
	if monitor == 0 {
		return
	}
	info := monitorInfo{CbSize: uint32(unsafe.Sizeof(monitorInfo{}))}
	ok, _, _ = procGetMonitorInfoW.Call(monitor, uintptr(unsafe.Pointer(&info)))
	if ok == 0 {
		return
	}

	c.placement = placement
	c.style = currentWindowStyle(c.hwnd)
	c.maximized = placement.ShowCmd == swMaximize
	c.fullscreen = true

	setWindowStyle(c.hwnd, (c.style&^wsOverlappedWindow)|wsPopup)
	area := info.RcMonitor
	procSetWindowPos.Call(
		c.hwnd, 0,
		uintptr(area.Left), uintptr(area.Top),
		uintptr(area.Right-area.Left), uintptr(area.Bottom-area.Top),
		swpFrameChanged,
	)
	logf("window entered fullscreen monitor=%dx%d", area.Right-area.Left, area.Bottom-area.Top)
}

func (c *windowController) leaveFullscreen() {
	if !c.fullscreen {
		return
	}
	c.fullscreen = false
	setWindowStyle(c.hwnd, c.style)
	area := c.placement.RcNormalPosition
	procSetWindowPos.Call(
		c.hwnd, 0,
		uintptr(area.Left), uintptr(area.Top),
		uintptr(area.Right-area.Left), uintptr(area.Bottom-area.Top),
		swpNoZOrder|swpNoActivate|swpFrameChanged,
	)
	if c.maximized {
		procShowWindowNative.Call(c.hwnd, swMaximize)
	} else {
		procShowWindowNative.Call(c.hwnd, swRestore)
	}
	logf("window left fullscreen")
}
