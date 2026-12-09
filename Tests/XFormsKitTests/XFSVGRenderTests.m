/* Copyright (c) 2026 the XFormsKit contributors. LGPL 2.1. */
/* What a form's SVG paints, by drawing it into a bitmap and looking at the
   pixels. How UDSVGKit draws is UDSVGKit's to test; these test what the
   form gives it. They run on every platform: the iOS form draws SVG too. */
#import <XCTest/XCTest.h>
#import <XFormsKit/XFormsKit.h>
#import <XFormsKit/XFSVG.h>
#import <XFormsKit/XFHostNode.h>
#import <XFormsKit/XFFormRows.h>
#import <CoreGraphics/CoreGraphics.h>
#if __has_include(<AppKit/AppKit.h>)
#import <AppKit/AppKit.h>
#endif

@interface XFSVGRenderTests : XCTestCase
@end

@implementation XFSVGRenderTests

- (void)setUp
{
    [super setUp];
#if __has_include(<AppKit/AppKit.h>)
    // Painting <text> rasterizes glyphs through the platform font
    // machinery, and GNUstep's font enumerator asserts unless the
    // shared NSApplication exists; on Apple it is harmless.
    [NSApplication sharedApplication];
#endif
}

- (void)collectSVG:(NSArray<XFHostNode *> *)nodes into:(NSMutableArray *)out
{
    for (XFHostNode *node in nodes) {
        if (node.element && [[node.element localName] isEqualToString:@"svg"]) {
            [out addObject:node];
        }
        [self collectSVG:node.children into:out];
    }
}

/// The colour at the middle of the drawing, as 0xRRGGBB (-1 if nothing
/// was painted there).
- (NSInteger)centreColourOf:(UDSVGDocument *)document
                      width:(size_t)width height:(size_t)height
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(NULL, width, height, 8, 0, space,
                                             kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (ctx == NULL) {
        return -1;
    }
    CGContextTranslateCTM(ctx, 0, height);
    CGContextScaleCTM(ctx, 1, -1);
    [document drawInContext:ctx rect:CGRectMake(0, 0, width, height)];
    uint8_t *data = CGBitmapContextGetData(ctx);
    size_t stride = CGBitmapContextGetBytesPerRow(ctx);
    uint8_t *px = data + (height / 2) * stride + (width / 2) * 4;
    NSInteger colour = px[3] == 0 ? -1 : (px[0] << 16) | (px[1] << 8) | px[2];
    CGContextRelease(ctx);
    return colour;
}

/// An SVG inside an xf:repeat paints THIS item's values.
///
/// Its AVTs evaluate against the in-scope context node, which the row
/// model carries from the repeat item the markup came from. Passing no
/// context (which the iOS form used to do) resolved `fill="{@code}"` on
/// the wrong node, so every flag in the flags sample came out the same
/// fallback grey while AppKit, which threads the same context through its
/// layout, drew them correctly.
- (void)testSVGInARepeatTakesItsColourFromItsOwnItem
{
    NSString *xml =
        @"<html xmlns=\"http://www.w3.org/1999/xhtml\""
        @"      xmlns:xf=\"http://www.w3.org/2002/xforms\">"
        @"  <head><xf:model><xf:instance><colors xmlns=\"\">"
        @"    <color name=\"Red\" code=\"#FF0000\"/>"
        @"    <color name=\"Blue\" code=\"#0000FF\"/>"
        @"  </colors></xf:instance></xf:model></head>"
        @"  <body><xf:repeat nodeset=\"color\">"
        @"    <svg xmlns=\"http://www.w3.org/2000/svg\" width=\"20\" height=\"20\">"
        @"      <rect x=\"0\" y=\"0\" width=\"20\" height=\"20\" style=\"fill:{@code}\"/>"
        @"    </svg>"
        @"  </xf:repeat></body></html>";
    NSError *error = nil;
    XFProcessor *p = [XFProcessor processorWithXMLString:xml error:&error];
    XCTAssertNotNil(p, @"%@", error);

    NSMutableArray<NSNumber *> *colours = [NSMutableArray array];
    for (XFFormSection *section in [XFFormRows sectionsForProcessor:p]) {
        for (XFFormRow *row in section.rows) {
            if (row.kind != XFFormRowKindMarkup) {
                continue;
            }
            NSMutableArray *svgs = [NSMutableArray array];
            [self collectSVG:row.hostNodes into:svgs];
            for (XFHostNode *node in svgs) {
                UDSVGDocument *document =
                    [UDSVGDocument xf_documentWithHostNode:node processor:p
                                               contextNode:row.contextNode];
                [colours addObject:@([self centreColourOf:document width:20 height:20])];
            }
        }
    }
    XCTAssertEqual(colours.count, (NSUInteger)2, @"one flag per repeat item");
    XCTAssertEqual(colours[0].integerValue, 0xFF0000L, @"the first item is red");
    XCTAssertEqual(colours[1].integerValue, 0x0000FFL, @"the second item is blue");
}

@end
