"""A small GDScript parser for tools/op_lint: enough of the language to know what every expression is made of."""
import re

TOKEN = re.compile(r'''
 (?P<ws>[ \t]+|\\\r?\n)
|(?P<comment>\#[^\n]*)
|(?P<nl>\r?\n)
|(?P<string>[r&^]?(?:"""(?:\\.|[^\\])*?"""|\'\'\'(?:\\.|[^\\])*?\'\'\'|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'))
|(?P<num>0[xX][0-9a-fA-F_]+|0b[01_]+|(?:\d[\d_]*\.(?!\.)[\d_]*|\.\d[\d_]*|\d[\d_]*)(?:[eE][+-]?\d+)?)
|(?P<node>[$%](?:"[^"]*"|[A-Za-z_%][\w/%]*))
|(?P<name>[^\W\d]\w*)
|(?P<op>\*\*=|<<=|>>=|\.\.\.|:=|->|==|!=|<=|>=|&&|\|\||\+=|-=|\*=|/=|%=|&=|\|=|\^=|\*\*|<<|>>|\.\.|[-+*/%&|^~!<>=()\[\]{},:;.@$])
''', re.X | re.S)

BEFORE_EXPR = {"return", "and", "or", "not", "in", "if", "elif", "else", "while", "is", "as", "await", "match", "when"}


class Tok:
    __slots__ = ("k", "v", "line", "first", "indent")

    def __init__(self, k, v, line, first, indent):
        self.k, self.v, self.line, self.first, self.indent = k, v, line, first, indent


def tokenize(src):
    out, line, i, first, indent = [], 1, 0, True, 0
    n = len(src)
    if src.startswith("\ufeff"):
        i = 1
    while i < n:
        prev = out[-1] if out else None
        m = TOKEN.match(src, i)
        if not m:
            raise SyntaxError("line %d: %r" % (line, src[i:i + 20]))
        k, v = m.lastgroup, m.group()
        if k == "node" and v[0] == "%" and prev is not None and not first and (
                (prev.k in ("name", "num", "string", "node") and prev.v not in BEFORE_EXPR) or prev.v in (")", "]", "}")):
            k, v = "op", "%"
        if k == "ws":
            if first and "\n" not in v:
                indent = len(v.expandtabs(4))
        elif k == "nl":
            first, indent = True, 0
        elif k != "comment":
            out.append(Tok(k, v, line, first, indent))
            first = False
        line += v.count("\n")
        i += len(v)
    out.append(Tok("eof", "", line, True, -1))
    return out


class Func:
    def __init__(self, cls, name, line):
        self.cls, self.name, self.line = cls, name, line
        self.params, self.ret, self.static, self.body = [], None, False, []
        self.outer = None          # a lambda: the function it stands in
        self.rest = False          # its last parameter takes all that is left (...args)


class Cls:
    def __init__(self, path, name, outer=None):
        self.path, self.name, self.outer = path, name, outer
        self.extends, self.global_name = None, None
        self.vars, self.consts, self.funcs, self.inner, self.enums = {}, {}, {}, {}, {}
        self.signals, self.enum_values = set(), set()
        self.signal_params = {}    # signal -> [(name, type)], for tools/signal_fit

    def label(self):
        return self.path if self.outer is None else self.outer.label() + "." + self.name


class Parser:
    """Statements: ("expr", e) ("return", e) ("pass",) ("var", name, type, infer, e, line) ("assign", op, target, e, line)
    ("if" | "while", e, block, else block) ("for", name, type, e, block, line) ("match", e, [(patterns, binds, guard, block)], line).
    Expressions: ("lit", type, text) ("id", name, line) ("attr", e, name) ("call", e, args, line) ("index", e, k)
    ("bin", op, a, b, line) ("un", op, a, line) ("tern", a, cond, b) ("as", e, type) ("is", e, type) ("lambda", Func)
    ("array", items) ("dict", pairs) ("await", e)."""

    def __init__(self, path, src):
        self.t = tokenize(src)
        self.i = 0
        self.depth = 0
        self.open = [-1]                                      # the indents of the blocks that are open here
        self.path = path

    def at(self):
        return self.t[self.i]

    def next(self):
        t = self.t[self.i]
        self.i += 1
        return t

    def is_(self, *vs):
        t = self.at()
        return t.k in ("op", "name") and t.v in vs and (self.depth > 0 or not t.first)

    def accept(self, *vs):
        return self.next() if self.is_(*vs) else None

    def expect(self, v):
        t = self.next()
        if t.v != v:
            raise SyntaxError("line %d: %r where %r belongs" % (t.line, t.v, v))
        return t

    # ---- classes
    def file(self):
        c = Cls(self.path, "")
        self.class_body(c, 0)
        return c

    def annotations(self):
        while self.at().v == "@" and self.at().k == "op":
            self.next()
            self.next()
            if self.at().v == "(" and not self.at().first:
                self.skip_parens()

    def class_body(self, c, indent):
        while True:
            t = self.at()
            if t.k == "eof" or (t.first and t.indent < indent):
                return
            self.annotations()
            t = self.at()
            if t.k == "eof":
                return
            static = False
            if t.v == "static" and t.k == "name":
                self.next()
                static = True
            t = self.next()
            v = t.v
            if v == "extends":
                c.extends = self.type_name()
            elif v == "class_name":
                c.global_name = self.next().v
                if self.accept("extends"):
                    c.extends = self.type_name()
            elif v == "signal":
                sig = Func(c, self.next().v, t.line)
                c.signals.add(sig.name)
                if self.is_("("):
                    self.signature(sig)
                c.signal_params[sig.name] = [(n, ty) for n, ty, _d in sig.params]
            elif v == "enum":
                self.enum(c)
            elif v == "class":
                inner = Cls(self.path, self.next().v, c)
                if self.accept("extends"):
                    inner.extends = self.type_name()
                self.expect(":")
                if self.at().first:
                    self.class_body(inner, self.at().indent)
                else:
                    self.next()
                c.inner[inner.name] = inner
            elif v in ("var", "const"):
                s = self.var_stmt(t.line)
                (c.consts if v == "const" else c.vars)[s[1]] = s
                if self.accept(":"):
                    self.accessors(c, s, t)
            elif v == "func":
                f = Func(c, self.next().v, t.line)
                f.static = static
                self.signature(f)
                if self.accept(":"):
                    f.body = self.block(indent)
                c.funcs[f.name] = f
            elif v in ("pass", ";") or t.k == "string":
                pass
            else:
                raise SyntaxError("line %d: %r at class level" % (t.line, v))

    def enum(self, c):
        name = self.next().v if self.at().k == "name" else None
        self.expect("{")
        vals = set()
        self.depth += 1
        while self.at().v != "}":
            if self.at().k == "name":
                vals.add(self.next().v)
                if self.accept("="):
                    self.expr()
            else:
                self.next()
        self.depth -= 1
        self.next()
        if name:
            c.enums[name] = vals
        else:
            c.enum_values |= vals

    def accessors(self, c, s, t):
        ind = self.at().indent
        while self.at().v in ("get", "set") and self.at().k == "name" and (not self.at().first or self.at().indent == ind):
            which = self.next().v
            f = Func(c, "@%s_%s" % (s[1], which), t.line)
            if self.accept("="):
                self.next()
            else:
                if self.accept("("):
                    if self.at().v != ")":
                        f.params = [(self.next().v, s[2] or "Variant", None)]
                    self.expect(")")
                self.expect(":")
                f.body = self.block(ind)
                c.funcs[f.name] = f
            self.accept(",")

    def skip_parens(self):
        d = 0
        while True:
            t = self.next()
            if t.k == "op" and t.v in ("(", "[", "{"):
                d += 1
            elif t.k == "op" and t.v in (")", "]", "}"):
                d -= 1
                if d == 0:
                    return

    def type_name(self):
        t = self.next()
        s = "path:" + t.v.strip("\"'") if t.k == "string" else t.v
        while self.accept("."):
            s += "." + self.next().v
        if self.accept("["):
            self.depth += 1
            parts = [self.type_name()]
            while self.accept(","):
                parts.append(self.type_name())
            self.depth -= 1
            self.expect("]")
            s += "[" + ", ".join(parts) + "]"
        return s

    def signature(self, f):
        self.expect("(")
        self.depth += 1
        while self.at().v != ")":
            if self.accept("..."):
                f.rest = True
            name = self.next().v
            typ, default = None, None
            if self.accept(":="):
                default = self.expr()
                typ = ("infer", default)
            else:
                if self.accept(":"):
                    typ = self.type_name()
                if self.accept("="):
                    default = self.expr()
            f.params.append((name, typ, default))
            self.accept(",")
        self.depth -= 1
        self.next()
        if self.accept("->"):
            f.ret = self.type_name()

    # ---- statements
    def block(self, parent):
        """After a colon. `parent`: the indent of the line that opened it."""
        saved, self.depth = self.depth, 0
        out = []
        if not self.at().first:
            while True:
                out.append(self.statement(parent))
                if self.at().v == ";" and not self.at().first:
                    self.next()
                    if not self.at().first:
                        continue
                break
        else:
            ind = self.at().indent
            self.open.append(ind)
            while ind > parent and self.at().k != "eof" and self.at().first and self.at().indent == ind:
                if self.at().k == "op" and self.at().v in (",", ")", "]", "}"):
                    break                                   # the call goes on, on a line of its own, as deep as the lambda's body
                out.append(self.statement(ind))
                while self.at().v == ";" and not self.at().first:
                    self.next()
                    if not self.at().first:
                        out.append(self.statement(ind))
                if not self.at().first:
                    break                                   # a lambda's body, closed by its call's bracket or comma
            self.open.pop()
        self.depth = saved
        return out

    def var_stmt(self, line):
        name = self.next().v
        typ, infer, e = None, False, None
        if self.accept(":="):
            infer, e = True, self.expr()
        else:
            nxt = self.t[self.i + 1]
            if self.is_(":") and nxt.k in ("name", "string") and not nxt.first and nxt.v not in ("get", "set"):
                self.next()
                typ = self.type_name()
            if self.accept("="):
                e = self.expr()
        return ("var", name, typ, infer, e, line)

    def statement(self, indent):
        t = self.at()
        if t.k == "op" and t.v == "@":
            self.annotations()
            t = self.at()
        v = t.v
        if t.k == "name":
            if v in ("pass", "break", "continue", "breakpoint"):
                self.next()
                return ("pass",)
            if v == "return":
                self.next()
                if self.at().first or (self.at().k == "op" and self.at().v in (";", ")", ",", "]", "}")):
                    return ("return", None)
                return ("return", self.expr())
            if v in ("var", "const"):
                self.next()
                return self.var_stmt(t.line)
            if v in ("if", "while", "elif"):
                self.next()
                e = self.expr()
                self.expect(":")
                b = self.block(indent)
                other = None
                n = self.at()
                if v != "while" and n.k == "name" and (n.first and n.indent == indent or not n.first):
                    if n.v == "elif":
                        other = [self.statement(indent)]
                    elif n.v == "else":
                        self.next()
                        self.expect(":")
                        other = self.block(indent)
                return ("while" if v == "while" else "if", e, b, other)
            if v == "for":
                self.next()
                name = self.next().v
                typ = self.type_name() if self.accept(":") else None
                self.expect("in")
                e = self.expr()
                self.expect(":")
                return ("for", name, typ, e, self.block(indent), t.line)
            nxt = self.t[self.i + 1]
            if v == "match" and not (nxt.k == "op" and nxt.v in ("=", ".", ":=")):
                return self.match_stmt(indent)
        e = self.expr()
        a = self.at()
        if a.k == "op" and not a.first and a.v in ("=", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "<<=", ">>=", "**="):
            self.next()
            return ("assign", a.v[:-1], e, self.expr(), a.line)
        return ("expr", e)

    def match_stmt(self, indent):
        t = self.next()
        e = self.expr()
        self.expect(":")
        arms = []
        ind = self.at().indent
        while self.at().first and self.at().indent == ind and ind > indent:
            pats, binds = [], []
            self.pattern(pats, binds)
            while self.accept(","):
                self.pattern(pats, binds)
            guard = self.expr() if self.accept("when") else None
            self.expect(":")
            arms.append((pats, binds, guard, self.block(ind)))
        return ("match", e, arms, t.line)

    def pattern(self, pats, binds):
        t = self.at()
        if t.k == "name" and t.v == "var":
            self.next()
            binds.append(self.next().v)
        elif t.k == "op" and t.v in ("[", "{"):
            close = {"[": "]", "{": "}"}[self.next().v]
            self.depth += 1
            while self.at().v != close:
                if self.at().v in (",", "..", ":"):
                    self.next()
                else:
                    self.pattern(pats, binds)
            self.depth -= 1
            self.next()
        elif t.v in ("_", ".."):
            self.next()
        else:
            pats.append(self.expr())

    # ---- expressions
    PREC = [("or", "||"), ("and", "&&"), None, ("in",), ("==", "!=", "<", ">", "<=", ">="), ("|",), ("^",), ("&",),
            ("<<", ">>"), ("+", "-"), ("*", "/", "%")]

    def expr(self):
        if self.at().first and self.depth == 0:              # a statement's first token
            t = self.at()
            self.t[self.i] = Tok(t.k, t.v, t.line, False, t.indent)
        e = self.ternary()
        while True:
            t = self.at()
            if self.accept("as"):
                e = ("as", e, self.type_name())
            elif e[0] == "as" and self.accept("if"):         # x as T if c else d
                c = self.level(0)
                self.expect("else")
                e = ("tern", e, c, self.ternary())
            elif e[0] == "as" and self.is_(*[o for lv in self.PREC if lv for o in lv]):
                self.next()
                e = ("bin", {"||": "or", "&&": "and"}.get(t.v, t.v), e, self.ternary(), t.line)
            else:
                return e

    def ternary(self):
        a = self.level(0)
        if self.accept("if"):
            c = self.level(0)
            self.expect("else")
            return ("tern", a, c, self.ternary())
        return a

    def level(self, k):
        if k == len(self.PREC):
            return self.unary()
        if self.PREC[k] is None:
            if self.is_("not", "!"):
                t = self.next()
                return ("un", "not", self.level(k), t.line)
            return self.level(k + 1)
        a = self.level(k + 1)
        while True:
            t = self.at()
            if self.is_(*self.PREC[k]):
                self.next()
                a = ("bin", {"||": "or", "&&": "and"}.get(t.v, t.v), a, self.level(k + 1), t.line)
            elif k == 3 and self.is_("not") and self.t[self.i + 1].v == "in":
                self.next()
                self.next()
                a = ("un", "not", ("bin", "in", a, self.level(k + 1), t.line), t.line)
            else:
                return a

    def unary(self):
        t = self.at()
        if t.k == "op" and t.v in ("-", "+", "~", "!"):
            self.next()
            return ("un", "not" if t.v == "!" else t.v, self.unary(), t.line)
        if t.k == "name" and t.v == "not":
            self.next()
            return ("un", "not", self.unary(), t.line)
        a = self.postfix()
        if self.is_("**"):
            t = self.next()
            a = ("bin", "**", a, self.unary(), t.line)
        while self.accept("is"):
            self.accept("not")
            a = ("is", a, self.type_name())
        return a

    def postfix(self):
        e = self.primary()
        while True:
            if self.accept("."):
                e = ("attr", e, self.next().v)
            elif self.is_("("):
                line = self.at().line
                e = ("call", e, self.items(")"), line)
            elif self.accept("["):
                self.depth += 1
                k = self.expr()
                self.depth -= 1
                self.expect("]")
                e = ("index", e, k)
            else:
                return e

    def items(self, close):
        self.next()
        self.depth += 1
        out = []
        while not (self.at().v == close and self.at().k == "op"):
            out.append(self.expr())
            if not self.accept(","):
                break
        self.depth -= 1
        self.expect(close)
        return out

    def primary(self):
        t = self.next()
        if t.k == "string":
            return ("lit", {"&": "StringName", "^": "NodePath"}.get(t.v[0], "String"), t.v)
        if t.k == "num":
            return ("lit", "int" if re.fullmatch(r"0[xX][\da-fA-F_]+|0b[01_]+|[\d_]+", t.v) else "float", t.v)
        if t.k == "node":
            return ("lit", "Node", t.v)
        if t.v == "(":
            self.depth += 1
            e = self.expr()
            self.depth -= 1
            self.expect(")")
            return e
        if t.v == "[":
            self.i -= 1
            return ("array", self.items("]"))
        if t.v == "{":
            self.depth += 1
            out = []
            while self.at().v != "}":
                k = self.expr()
                if self.accept("="):                         # {name = value}
                    k = ("lit", "String", k[1] if k[0] == "id" else "")
                else:
                    self.expect(":")
                out.append((k, self.expr()))
                if not self.accept(","):
                    break
            self.depth -= 1
            self.expect("}")
            return ("dict", out)
        if t.k == "name":
            if t.v == "func":
                return self.lambda_(t)
            if t.v == "await":
                return ("await", self.unary())
            if t.v in ("true", "false"):
                return ("lit", "bool", t.v)
            if t.v == "null":
                return ("lit", "null", t.v)
            if t.v in ("PI", "TAU", "INF", "NAN"):
                return ("lit", "float", t.v)
            return ("id", t.v, t.line)
        raise SyntaxError("line %d: %r in an expression" % (t.line, t.v))

    def lambda_(self, t):
        f = Func(None, "lambda", t.line)
        if self.at().k == "name":
            self.next()
        self.signature(f)
        self.expect(":")
        # Its body is deeper than the block it stands in; not always than its own line, which may be another lambda's last.
        f.body = self.block(self.open[-1])
        return ("lambda", f)
