/*
 * pngpaste
 */

#import <Foundation/Foundation.h>
#import <Cocoa/Cocoa.h>
#import <unistd.h>

#define APP_NAME "pngpaste"
#define APP_VERSION "0.2.3"
#define PDF_SCALE_FACTOR 1.5
#define STDOUT_FILENAME "-"

// Exit codes
#define EXIT_ERR_USAGE          1   // Invalid arguments or usage error
#define EXIT_ERR_NO_CLIPBOARD   2   // No image data on clipboard
#define EXIT_ERR_CONVERT        3   // Could not convert image format
#define EXIT_ERR_WRITE_PERM     4   // Permission denied writing file
#define EXIT_ERR_WRITE_PATH     5   // Invalid output path
#define EXIT_ERR_WRITE_DISK     6   // Disk full or I/O error
#define EXIT_ERR_STDOUT         7   // Error writing to stdout
#define EXIT_ERR_INTERNAL       99  // Unexpected internal error

typedef enum imageType
{
    ImageTypeNone = 0,
    ImageTypePDF,
    ImageTypeBitmap,
} ImageType;

typedef struct parameters
{
    NSString *outputFile;
    BOOL wantsVersion;
    BOOL wantsUsage;
    BOOL wantsStdout;
    BOOL wantsBase64;
    BOOL malformed;
} Parameters;

typedef struct pasteboardResult
{
    NSData *imageData;
    int errorCode;
    const char *errorMessage;
} PasteboardResult;

void usage ();
void fatal (const char *msg);
void fatalWithCode (int exitCode, const char *msg);
void version ();
int getWriteErrorExitCode (NSError *error);

ImageType extractImageType (NSImage *image);
NSBitmapImageRep *removeAlphaChannel (NSBitmapImageRep *bitmapRep);
NSData *renderImageData (NSImage *image, NSBitmapImageFileType bitmapImageFileType);
NSData *renderFromBitmap (NSImage *image, NSBitmapImageFileType bitmapImageFileType);
NSData *renderFromPDF (NSImage *image, NSBitmapImageFileType bitmapImageFileType);
NSBitmapImageFileType getBitmapImageFileTypeFromFilename (NSString *filename);
PasteboardResult getPasteboardImageData (NSBitmapImageFileType bitmapImageFileType);

Parameters parseArguments (int argc, char* const argv[]);


int main (int argc, char * const argv[]);
