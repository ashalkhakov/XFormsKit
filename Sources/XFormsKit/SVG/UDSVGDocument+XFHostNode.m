/* UDSVGDocument+XFHostNode.m — an <svg> host node as a UDSVGKit document
   (XFSVG.h).
   Copyright (c) 2026 the XFormsKit contributors. LGPL 2.1. */
#import "XFSVG.h"
#import "XFAVT.h"
#import "XFHostNode.h"
#import "XFControl.h"
#import "XFGroup.h"
#import "XFRepeat.h"
#import "XFSwitch.h"
#import "XFProcessor.h"
#import "XFModel.h"
#import "XFInstance.h"
#import "XFExprContext.h"

static NSString *XFSVGCollapse(NSString *text)
{
    NSMutableArray *kept = [NSMutableArray array];
    for (NSString *part in [text componentsSeparatedByCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]]) {
        if (part.length) {
            [kept addObject:part];
        }
    }
    return [kept componentsJoinedByString:@" "];
}

static void XFSVGBuildChildren(NSArray<XFHostNode *> *hostChildren, XFExprContext *ctx,
                               NSMutableArray<UDSVGNode *> *out);

static UDSVGNode *XFSVGBuildElement(XFHostNode *hn, XFExprContext *ctx)
{
    NSMutableDictionary *attributes = [NSMutableDictionary dictionary];
    for (XFXMLNode *attr in [hn.element attributes]) {
        NSString *name = [attr localName] ?: [attr name];
        if (name.length == 0 || [[attr name] hasPrefix:@"xmlns"]) {
            continue;
        }
        NSString *value = [attr stringValue] ?: @"";
        if ([value rangeOfString:@"{"].location != NSNotFound) {
            value = [XFAVT resolveString:value element:hn.element inContext:ctx];
        }
        attributes[name] = value;
    }
    NSString *tag = hn.tag ?: @"";
    NSMutableArray *children = [NSMutableArray array];
    BOOL text = [tag isEqualToString:@"text"] || [tag isEqualToString:@"tspan"];
    if (!text) {
        XFSVGBuildChildren(hn.children, ctx, children);
    }
    UDSVGNode *node = [UDSVGNode nodeWithTag:tag attributes:attributes children:children];
    node.representedObject = hn.element;
    if (text) {
        // the host's text and xf:output values, tspans' included
        node.text = XFSVGCollapse([hn textContent] ?: @"");
    }
    return node;
}

static void XFSVGBuildChildren(NSArray<XFHostNode *> *hostChildren, XFExprContext *ctx,
                               NSMutableArray<UDSVGNode *> *out)
{
    for (XFHostNode *hn in hostChildren) {
        if (hn.kind == XFHostNodeKindControl) {
            XFControl *control = hn.control;
            if ([control isKindOfClass:[XFRepeat class]]) {
                XFRepeat *repeat = (XFRepeat *)control;
                for (XFRepeatItem *item in repeat.items) {
                    XFExprContext *itemCtx = [ctx cloneWithNode:item.node
                                                       position:item.position
                                                       nodeList:repeat.nodes];
                    XFSVGBuildChildren(item.hostNodes, itemCtx, out);
                }
            } else if ([control isKindOfClass:[XFSwitch class]]) {
                XFCase *selected = [(XFSwitch *)control selectedCase];
                if (selected != nil) {
                    XFSVGBuildChildren([selected hostNodes], ctx, out);
                }
            } else if ([control isKindOfClass:[XFGroup class]]) {
                if (!control.relevant) {
                    continue;
                }
                XFExprContext *childCtx = ctx;
                if (control.boundNode != nil) {
                    childCtx = [ctx cloneWithNode:control.boundNode position:1
                                         nodeList:@[ control.boundNode ]];
                }
                XFSVGBuildChildren([(XFGroup *)control hostNodes], childCtx, out);
            }
            // other controls add nothing: an output's value is gathered by
            // its <text>
            continue;
        }
        if (hn.element != nil) {
            [out addObject:XFSVGBuildElement(hn, ctx)];
        }
    }
}

@implementation UDSVGDocument (XFHostNode)

+ (instancetype)xf_documentWithHostNode:(XFHostNode *)hostNode
                              processor:(XFProcessor *)processor
                            contextNode:(XFXMLNode *)contextNode
{
    XFExprContext *ctx = [[XFExprContext alloc] initWithNode:
        contextNode ?: [[processor defaultInstance] documentElement]];
    ctx.model = processor.model;
    return [self documentWithRootNode:XFSVGBuildElement(hostNode, ctx)];
}

- (CGRect)xf_frameOfElement:(XFXMLElement *)element
{
    if (element == nil) {
        return CGRectZero;
    }
    return [self frameOfNodesPassingTest:^BOOL(UDSVGNode *node) {
        return node.representedObject == element;
    }];
}

@end
