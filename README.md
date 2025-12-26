pngpaste
========

Paste PNG into files on MacOS, much like `pbpaste` does for text.

However instead of `pngpaste > thefile.png`, it's `pngpaste thefile.png`,
so one does not accidentally barf binary into the console.

### Motivation

[http://apple.stackexchange.com/q/11100/4795](http://apple.stackexchange.com/q/11100/4795)

### Build

    $ make all

### Installation

From source:

    $ make all
    $ sudo make install

Or with Homebrew:

    $ brew install pngpaste

### Usage

    $ pngpaste hooray.png

### Bonus and Disclaimers

Supported input formats are PNG, PDF, GIF, TIF, JPEG.

Supported output formats are PNG, GIF, JPEG, TIFF.

Output formats are determined by the provided filename extension,
falling back to PNG.

When converting images with transparency (e.g., GIF, PNG) to JPEG,
the transparent areas are composited onto a white background.

Note: EXIF metadata is not preserved during format conversions.

### Exit Codes

| Code | Description |
|------|-------------|
| 0 | Success |
| 1 | Invalid arguments or usage error |
| 2 | No image data found on clipboard |
| 3 | Could not convert image format |
| 4 | Permission denied writing output file |
| 5 | Invalid output path |
| 6 | Disk full or I/O error |
| 7 | Error writing to stdout |

### Testing

Run the test suite:

    $ make test
