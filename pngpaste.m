/*
 * pngpaste
 */

#import "pngpaste.h"

void
usage ()
{
    fprintf(stderr,
        "Usage: %s [OPTIONS] <dest.png>\n"
        "\t-\t" "Print to standard output" "\n"
        "\t-b\t" "Print to standard output as base64" "\n"
        "\t-v\t" "Version" "\n"
        "\t-h,-?\t" "This usage" "\n",
        APP_NAME);
}

void
fatal (const char *msg)
{
    if (msg != NULL) {
        fprintf(stderr, "%s: %s\n", APP_NAME, msg);
    }
}

void
fatalWithCode (int exitCode, const char *msg)
{
    if (msg != NULL) {
        fprintf(stderr, "%s: %s (exit code %d)\n", APP_NAME, msg, exitCode);
    }
}

int
getWriteErrorExitCode (NSError *error)
{
    if (error == nil) {
        return EXIT_ERR_WRITE_DISK;
    }

    NSInteger code = [error code];

    // Check for permission errors
    if (code == NSFileWriteNoPermissionError ||
        code == NSFileReadNoPermissionError) {
        return EXIT_ERR_WRITE_PERM;
    }

    // Check for path errors
    if (code == NSFileNoSuchFileError ||
        code == NSFileWriteInvalidFileNameError) {
        return EXIT_ERR_WRITE_PATH;
    }

    // Check for disk space errors
    if (code == NSFileWriteOutOfSpaceError) {
        return EXIT_ERR_WRITE_DISK;
    }

    // Default to disk error for other write failures
    return EXIT_ERR_WRITE_DISK;
}

void
version ()
{
    fprintf(stderr, "%s %s\n", APP_NAME, APP_VERSION);
}

ImageType
extractImageType (NSImage *image)
{
    ImageType imageType = ImageTypeNone;
    if (image != nil) {
        NSArray *reps = [image representations];
        NSImageRep *rep = [reps lastObject];
        if ([rep isKindOfClass:[NSPDFImageRep class]]) {
            imageType = ImageTypePDF;
        } else if ([rep isKindOfClass:[NSBitmapImageRep class]]) {
            imageType = ImageTypeBitmap;
        }
    }
    return imageType;
}

NSData *
renderImageData (NSImage *image, NSBitmapImageFileType bitmapImageFileType)
{
    ImageType imageType = extractImageType(image);
    switch (imageType) {
    case ImageTypeBitmap:
        return renderFromBitmap(image, bitmapImageFileType);
        break;
    case ImageTypePDF:
        return renderFromPDF(image, bitmapImageFileType);
        break;
    case ImageTypeNone:
    default:
        return nil;
        break;
    }
}

/*
 * Removes alpha channel by compositing image onto white background.
 * Returns a new NSBitmapImageRep without alpha, or the original if no alpha.
 */
NSBitmapImageRep *
removeAlphaChannel (NSBitmapImageRep *bitmapRep)
{
    if (![bitmapRep hasAlpha]) {
        return bitmapRep;
    }

    NSSize size = NSMakeSize([bitmapRep pixelsWide], [bitmapRep pixelsHigh]);
    NSRect bounds = NSMakeRect(0, 0, size.width, size.height);

    NSImage *composited = [[NSImage alloc] initWithSize:size];
    [composited lockFocus];
    [[NSColor whiteColor] set];
    NSRectFill(bounds);
    [bitmapRep drawInRect:bounds];
    [composited unlockFocus];

    NSData *tiffData = [composited TIFFRepresentation];
    [composited release];

    return [NSBitmapImageRep imageRepWithData:tiffData];
}

NSData *
renderFromBitmap (NSImage *image, NSBitmapImageFileType bitmapImageFileType)
{
    NSArray *reps = [image representations];
    NSBitmapImageRep *bitmapRep = (NSBitmapImageRep *)[reps lastObject];

    // JPEG doesn't support alpha - composite onto white background
    if (bitmapImageFileType == NSBitmapImageFileTypeJPEG) {
        bitmapRep = removeAlphaChannel(bitmapRep);
        if (bitmapRep == nil) {
            return nil;
        }
        return [bitmapRep representationUsingType:bitmapImageFileType
                                       properties:@{NSImageCompressionFactor: @(0.9)}];
    }

    return [NSBitmapImageRep representationOfImageRepsInArray:reps
                                                    usingType:bitmapImageFileType
                                                   properties:@{}];
}

NSData *
renderFromPDF (NSImage *image, NSBitmapImageFileType bitmapImageFileType)
{
    NSPDFImageRep *pdfImageRep =
        (NSPDFImageRep *)[[image representations] lastObject];
    CGFloat factor = PDF_SCALE_FACTOR;
    NSRect bounds = NSMakeRect(
        0, 0,
        pdfImageRep.bounds.size.width * factor,
        pdfImageRep.bounds.size.height * factor);

    NSImage *genImage = [[NSImage alloc] initWithSize:bounds.size];
    [genImage lockFocus];
    [[NSColor whiteColor] set];
    NSRectFill(bounds);
    [pdfImageRep drawInRect:bounds];
    [genImage unlockFocus];

    NSData *genImageData = [genImage TIFFRepresentation];
    return [[NSBitmapImageRep imageRepWithData:genImageData]
                       representationUsingType:bitmapImageFileType
                                    properties:@{}];
}

/*
 * Returns NSBitmapImageFileType based off of filename extension
 */
NSBitmapImageFileType
getBitmapImageFileTypeFromFilename (NSString *filename)
{
    static NSDictionary *lookup;
    if (lookup == nil) {
        lookup = @{
            @"gif": [NSNumber numberWithInt:NSBitmapImageFileTypeGIF],
            @"jpeg": [NSNumber numberWithInt:NSBitmapImageFileTypeJPEG],
            @"jpg": [NSNumber numberWithInt:NSBitmapImageFileTypeJPEG],
            @"png": [NSNumber numberWithInt:NSBitmapImageFileTypePNG],
            @"tif": [NSNumber numberWithInt:NSBitmapImageFileTypeTIFF],
            @"tiff": [NSNumber numberWithInt:NSBitmapImageFileTypeTIFF],
        };
    }
    NSBitmapImageFileType bitmapImageFileType = NSBitmapImageFileTypePNG;
    if (filename != nil) {
        NSArray *words = [filename componentsSeparatedByString:@"."];
        NSUInteger len = [words count];
        if (len > 1) {
            NSString *extension = (NSString *)[words objectAtIndex:(len - 1)];
            NSString *lowercaseExtension = [extension lowercaseString];
            NSNumber *value = lookup[lowercaseExtension];
            if (value != nil) {
                bitmapImageFileType = [value unsignedIntegerValue];
            }
        }
    }
    return bitmapImageFileType;
}

/*
 * Returns PasteboardResult with image data or error information
 */
PasteboardResult
getPasteboardImageData (NSBitmapImageFileType bitmapImageFileType)
{
    PasteboardResult result;
    result.imageData = nil;
    result.errorCode = EXIT_SUCCESS;
    result.errorMessage = NULL;

    NSPasteboard *pasteBoard = [NSPasteboard generalPasteboard];
    NSImage *image = [[NSImage alloc] initWithPasteboard:pasteBoard];

    if (image == nil) {
        result.errorCode = EXIT_ERR_NO_CLIPBOARD;
        result.errorMessage = "No image data found on the clipboard";
        return result;
    }

    ImageType imageType = extractImageType(image);
    if (imageType == ImageTypeNone) {
        result.errorCode = EXIT_ERR_CONVERT;
        result.errorMessage = "Clipboard contains unsupported image type";
        [image release];
        return result;
    }

    NSData *imageData = renderImageData(image, bitmapImageFileType);
    [image release];

    if (imageData == nil) {
        result.errorCode = EXIT_ERR_CONVERT;
        result.errorMessage = "Could not convert clipboard image to requested format";
        return result;
    }

    result.imageData = imageData;
    return result;
}

Parameters
parseArguments (int argc, char* const argv[])
{
    Parameters params;

    params.outputFile = nil;
    params.wantsVersion = NO;
    params.wantsUsage = NO;
    params.wantsBase64 = NO;
    params.wantsStdout = NO;
    params.malformed = NO;

    int ch;
    while ((ch = getopt(argc, argv, "bvh?")) != -1) {
        switch (ch) {
        case 'b':
            params.wantsBase64 = YES;
            return params;
            break;
        case 'v':
            params.wantsVersion = YES;
            return params;
            break;
        case 'h':
        case '?':
            params.wantsUsage = YES;
            return params;
            break;
        default:
            params.malformed = YES;
            return params;
            break;
        }
    }

    if (argc < 2) {
        params.malformed = YES;
    } else if (!strcmp(argv[1],STDOUT_FILENAME)) {
        params.wantsStdout = YES;
    } else {
        params.outputFile =
            [[NSString alloc] initWithCString:argv[1]
                                     encoding:NSUTF8StringEncoding];
    }
    return params;
}

int
main (int argc, char * const argv[])
{
    Parameters params = parseArguments(argc, argv);
    if (params.malformed) {
        usage();
        return EXIT_ERR_USAGE;
    } else if (params.wantsUsage) {
        usage();
        return EXIT_SUCCESS;
    } else if (params.wantsVersion) {
        version();
        return EXIT_SUCCESS;
    }

    NSBitmapImageFileType bitmapImageFileType =
        getBitmapImageFileTypeFromFilename(params.outputFile);
    PasteboardResult result = getPasteboardImageData(bitmapImageFileType);
    int exitCode;

    if (result.errorCode != EXIT_SUCCESS) {
        fatal(result.errorMessage);
        exitCode = result.errorCode;
    } else if (params.wantsStdout) {
        NSFileHandle *stdoutHandle =
            (NSFileHandle *)[NSFileHandle fileHandleWithStandardOutput];
        @try {
            [stdoutHandle writeData:result.imageData];
            exitCode = EXIT_SUCCESS;
        } @catch (NSException *exception) {
            fatal("Error writing to stdout");
            exitCode = EXIT_ERR_STDOUT;
        }
    } else if (params.wantsBase64) {
        NSFileHandle *stdoutHandle =
            (NSFileHandle *)[NSFileHandle fileHandleWithStandardOutput];
        NSData *base64Data = [result.imageData base64EncodedDataWithOptions:0];
        @try {
            [stdoutHandle writeData:base64Data];
            exitCode = EXIT_SUCCESS;
        } @catch (NSException *exception) {
            fatal("Error writing to stdout");
            exitCode = EXIT_ERR_STDOUT;
        }
    } else {
        NSError *writeError = nil;
        BOOL success = [result.imageData writeToFile:params.outputFile
                                             options:NSDataWritingAtomic
                                               error:&writeError];
        if (success) {
            exitCode = EXIT_SUCCESS;
        } else {
            exitCode = getWriteErrorExitCode(writeError);
            switch (exitCode) {
                case EXIT_ERR_WRITE_PERM:
                    fatal("Permission denied writing to file");
                    break;
                case EXIT_ERR_WRITE_PATH:
                    fatal("Invalid output path");
                    break;
                case EXIT_ERR_WRITE_DISK:
                default:
                    fatal("Could not write to file");
                    break;
            }
        }
    }

    // Cleanup
    if (params.outputFile != nil) {
        [params.outputFile release];
    }

    return exitCode;
}
