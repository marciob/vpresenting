# vPresenting

A floating camera bubble for macOS screen recordings. It is a small, free
alternative to the camera bubble in Loom.

vPresenting shows your camera in a bubble that stays above all other windows.
It does not record. Use the macOS screen recorder (Cmd+Shift+5) or QuickTime
to record the screen. The recording includes the bubble.

## Features

- The bubble stays above all windows, also above full-screen apps.
- Three shapes: circle, rounded square, wide (16:9).
- Change the size with the − and + buttons, or scroll or pinch on the bubble.
- Drag the bubble to move it. Near a screen edge, it snaps to that edge.
- The app keeps the last shape, size, and position.
- The image is mirrored, like a selfie camera.
- One Swift file. No dependencies.

## Requirements

- macOS 14 or later
- Xcode Command Line Tools (`xcode-select --install`)

## Build and install

```sh
git clone https://github.com/marciob/vpresenting.git
cd vpresenting
./build.sh --install
```

`./build.sh` builds `vPresenting.app` in the project folder.
With `--install`, it also copies the app to `/Applications`.

The build script signs the app with an ad-hoc signature. The first time you
open the app, macOS asks for access to the camera. Click **Allow**.

## Use

1. Open vPresenting (Cmd+Space, then type "vPresenting").
2. Move the pointer onto the bubble to show the controls.
3. Select a shape, then change the size.
4. Drag the bubble to a corner.
5. Press Cmd+Shift+5 and start the recording.
6. To stop the recording, press Cmd+Ctrl+Esc.
7. To close vPresenting, click **×** on the bubble.

## Troubleshooting

- **The bubble is black.** Open System Settings > Privacy & Security >
  Camera. Turn on vPresenting, then open the app again.
- **The recording stops by itself.** Make sure that the disk has sufficient
  free space. When free space is low, macOS stops the screen recording.

## License

MIT. See [LICENSE](LICENSE).
