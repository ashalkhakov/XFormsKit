/* XFSVGView.m — the view a form shows an <svg> in: UDSVGKit's view, its
   document built from the form's host nodes.
   Copyright (c) 2026 the XFormsKit contributors. LGPL 2.1. */

#import "XFAppKitPriv.h"

void XFAppKitHasSVGFile(void) {}

@implementation XFSVGView {
    XFHostNode *_hostNode;
    __weak XFProcessor *_processor;
    XFXMLNode *_contextNode;
}

- (instancetype)initWithHostNode:(XFHostNode *)hostNode
                       processor:(XFProcessor *)processor
                     contextNode:(XFXMLNode *)contextNode
{
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _hostNode = hostNode;
        _processor = processor;
        _contextNode = contextNode;
        [self rebuild];
    }
    return self;
}

- (void)rebuildWithHostNode:(XFHostNode *)hostNode contextNode:(XFXMLNode *)contextNode
{
    _hostNode = hostNode;
    _contextNode = contextNode;
    [self rebuild];
}

- (void)rebuild
{
    XFProcessor *processor = _processor;
    if (processor == nil) {
        return;
    }
    self.document = [UDSVGDocument xf_documentWithHostNode:_hostNode
                                                 processor:processor
                                               contextNode:_contextNode];
    [self setFrameSize:NSSizeFromCGSize(self.document.size)];
}

- (XFXMLElement *)hostElementAtPoint:(CGPoint)point
{
    return [[self nodeAtPoint:NSPointFromCGPoint(point)] representedObject];
}

- (CGRect)frameOfHostElement:(XFXMLElement *)element
{
    if (element == nil) {
        return CGRectZero;
    }
    return NSRectToCGRect([self frameOfNodesPassingTest:^BOOL(UDSVGNode *node) {
        return node.representedObject == element;
    }]);
}

@end
