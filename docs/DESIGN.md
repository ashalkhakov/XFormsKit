# Design

XFormsKit's objects are designed by their responsibilities (Wirfs-Brock and
Wilkerson's Responsibility-Driven Design; Wirfs-Brock and McKean, *Object
Design: Roles, Responsibilities, and Collaborations*). Each responsibility,
something an object knows, does or decides, has one owner: the object that
holds the information it needs. Others ask that object; they do not work it
out again.

The engine is a translation of XSLTForms: most engine classes carry the name
of the XSLTForms object they translate (`XFBind` is `XsltForms_bind`), and
[XSLTForms-mapping.md](XSLTForms-mapping.md) pairs them up.

## Roles

| Role | Here |
|---|---|
| **Information holder** knows facts and answers questions about them | `XFInstance` (an instance's data), `XFNodeState` (a data node's model item properties), `XFHostNode` (the form's markup, read once), `XFFormRow`, `XFFormSection` |
| **Structurer** keeps objects and the links between them | `XFModel` (instances, binds, submissions, repeats), `XFProcessor` (models, controls, actions, subforms by id) |
| **Service provider** does one kind of work on request | `XFXPath`, `XFBinding`, `XFMIPBinding`, `XFAVT` (expressions), `XFFormRows` (the host tree as rows), `UDSVGDocument (XFHostNode)` (the host tree as a drawing), `XFHostEdit` (changes to the form's markup) |
| **Coordinator** runs a sequence others carry out | `XFProcessor` (rebuild, recalculate, revalidate, refresh; events), `XFSubmission` (serialize, send, replace) |
| **Controller** decides what happens on a person's action | `XFControl` and its kinds, `XFRepeat`, the actions (`XFAbstractAction` and its kinds) |
| **Interfacer** turns objects into what a person sees, and back | `XFFormView` (AppKit, GNUstep), `XFFormViewController` (UIKit), `XFSVGView`; in XFormsDesignKit the inspectors, editors and `XFDWindowController` |

## Where a responsibility goes

- **What a data node is** (required, read-only, relevant, valid, its type)
  is `XFNodeState`'s, on the node; a bind writes it and controls read it.
- **What a control shows and accepts** is the control's: it evaluates its
  binding, takes a typed value (`-commitStringValue:error:`) and refuses one
  its type does not allow. A view never writes instance data itself.
- **Finding** an instance, bind, submission or repeat by id is the model's;
  a control or action by id is the processor's.
- **Making** a model, instance, bind or control is its class's
  (`+…WithElement:…`), from the host document's element.
- **Changing the form** (inserting, moving, deleting elements, setting
  attributes) is `XFHostEdit`'s: it writes the host document and tells the
  processor, which recompiles the affected part. Controls and binds are views
  of the markup, never edited directly.
- **Drawing SVG** is UDSVGKit's. XFormsKit's share is building a
  `UDSVGDocument` from a host `<svg>`: templates resolved, repeats and
  switches expanded, each node's `representedObject` the host element it
  came from, so a hit or a frame leads back to markup.
- **Laying out** is the view's: `XFFormView` places widgets from the host
  tree; on iOS `XFFormRows` flattens it into rows and `XFFormViewController`
  shows them.
- **A free C function** is only for a value's arithmetic or what belongs to
  no object.

## Cards

### Processor (`XFProcessor`)
- **Knows:** the host document, its models, controls, actions and subforms,
  the focused control, the effective language.
- **Decides:** the order of rebuild, recalculate, revalidate and refresh;
  where an event goes.
- **Does:** loads a form from a URL or a string; loads and unloads subforms;
  focuses and blurs controls; closes.
- **Collaborates with:** `XFModel`, `XFControl`, `XFAbstractAction`,
  `XFHostNode`.

### Model (`XFModel`)
- **Knows:** its instances, binds, submissions and repeats, by id; its
  translations (itext).
- **Does:** finds the instance holding a node; adopts and drops elements as
  the form changes; refreshes its controls.
- **Collaborates with:** `XFInstance`, `XFBind`, `XFSubmission`.

### Instance (`XFInstance`)
- **Knows:** its data document and the one it started as.
- **Does:** constructs, resets, revalidates; replaces itself or a node with
  XML; converts JSON and CSV in and out.

### Bind (`XFBind`)
- **Does:** selects its nodes, records what they depend on, gives them its
  type and model item properties, calculates; does the same for its child
  binds.
- **Collaborates with:** `XFMIPBinding`, `XFNodeState`.

### Node state (`XFNodeState`)
- **Knows:** one data node's binds and model item properties.

### Control (`XFControl` and its kinds)
- **Knows:** its element, binding, label, the node it is bound to and that
  node's model item properties.
- **Decides:** whether a value is allowed (type, input mode); whether it is a
  value control, a trigger, block level.
- **Does:** refreshes in a context; commits a value; takes focus.
- **Collaborates with:** `XFBinding`, `XFProcessor`.

### Repeat (`XFRepeat`)
- **Knows:** its items, each with its node and cloned controls; the index.
- **Does:** rebuilds its items; inserts and deletes items; moves the index.

### Host node (`XFHostNode`)
- **Knows:** one piece of the form's markup: its kind, tag, attributes,
  children, and the control it stands for.
- **Decides:** whether it is block or inline, whether it holds controls.
- **Makes:** the nodes for an element's children, with their controls.

### Host edit (`XFHostEdit`)
- **Decides:** what may be inserted under which parent; a unique id.
- **Does:** inserts, moves and deletes elements, sets attributes and support
  children, each with its undo, and tells the processor.

### Expressions (`XFXPath`, `XFBinding`, `XFMIPBinding`, `XFAVT`)
- **Does:** compiles and evaluates XPath; binds an element by `ref` or
  `bind`; caches a model item property per node; evaluates attribute value
  templates.

### Submission (`XFSubmission`)
- **Does:** serializes the data it names, sends it, replaces an instance or
  the form with the answer; previews the request.

### SVG from the host tree (`UDSVGDocument (XFHostNode)`)
- **Makes:** a `UDSVGDocument` from a host `<svg>`, in a context node.
- **Does:** measures the frame of the nodes made from one host element.
- **Collaborates with:** `XFHostNode`, `XFAVT`; UDSVGKit draws.

### SVG view (`XFSVGView`, a `UDSVGView`)
- **Knows:** its host node, processor and context node.
- **Does:** rebuilds its document on refresh; finds the host element at a
  point and the frame of one.

### Form view (`XFFormView`)
- **Does:** lays out the host tree with AppKit widgets; finds the control or
  SVG element at a point and their frames.
- **Collaborates with:** `XFProcessor`, `XFControl`, `XFSVGView`.

### Rows (`XFFormRows`, `XFFormSection`, `XFFormRow`)
- **Does:** flattens the host tree into sections and rows, one kind of row
  per kind of control; a row is a view of a control, never its owner.

### Form view controller (`XFFormViewController`, iOS)
- **Does:** shows the rows in a grouped table; binds a cell to its control
  while it is on screen.
- **Collaborates with:** `XFFormRows`, `XFControl`.
