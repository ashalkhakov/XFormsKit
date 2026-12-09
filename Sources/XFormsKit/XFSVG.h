#import <Foundation/Foundation.h>
#import <XFormsKit/XFXMLTypes.h>
#import <UDSVGKit/UDSVGKit.h>
#if __has_include(<AppKit/AppKit.h>)
#import <UDSVGKitUI/UDSVGKitUI.h>
#endif

@class XFHostNode;
@class XFProcessor;

NS_ASSUME_NONNULL_BEGIN

/// SVG in a form, drawn by UDSVGKit. XSLTForms keeps SVG elements in the
/// live document and lets the browser draw them, with AVTs ({expr}
/// attributes) and nested xf:repeat / xf:output giving the dynamic parts
/// (the piechart, gantt and flags samples). Here the host DOM, reached
/// through the XFHostNode tree, is turned into UDSVGKit's nodes: every
/// attribute through XFAVT, in the element's in-scope context (a repeat
/// item gives its node and position(), a bound group its node), xf:repeat
/// items, bound groups and the selected case expanded, a <text>'s content
/// gathered with xf:output values. Each node's representedObject is the
/// host element it came from (a repeat template element: once per item).
@interface UDSVGDocument (XFHostNode)

/// The document of an <svg> host node, its AVTs resolved against
/// `contextNode` (nil: the default instance's root).
+ (instancetype)xf_documentWithHostNode:(XFHostNode *)hostNode
                              processor:(XFProcessor *)processor
                            contextNode:(nullable XFXMLNode *)contextNode;

/// The box around what is drawn from `element` (each of a repeat template
/// element's items), in document coordinates. CGRectZero when it paints
/// nothing.
- (CGRect)xf_frameOfElement:(XFXMLElement *)element;

@end

#if __has_include(<AppKit/AppKit.h>)

/// The view XFFormView places for an XFHostNodeKindSVG node, the size of
/// its document. `rebuild` resolves the document again (fresh AVT and
/// output values); the form view calls it as it refreshes.
@interface XFSVGView : UDSVGView

- (instancetype)initWithHostNode:(XFHostNode *)hostNode
                       processor:(XFProcessor *)processor
                     contextNode:(nullable XFXMLNode *)contextNode;

- (void)rebuild;
/// Re-targets the view at the host node and context of a new layout pass
/// (the same <svg> element; a repeat item's host tree is rebuilt on every
/// refresh) and resolves it again.
- (void)rebuildWithHostNode:(XFHostNode *)hostNode contextNode:(nullable XFXMLNode *)contextNode;

/* The designer's overlay picks through these, in the view's coordinates. */
- (nullable XFXMLElement *)hostElementAtPoint:(CGPoint)point;
- (CGRect)frameOfHostElement:(XFXMLElement *)element;

@end

#endif

NS_ASSUME_NONNULL_END
