# Text: search and analysis

Search, compare, tokenize, and measure text.

Modules on this page:

- [`std.text.regex`](#std-text-regex)
- [`std.text.words`](#std-text-words)
- [`std.text.search`](#std-text-search)
- [`std.text.diff`](#std-text-diff)
- [`std.text.lcs`](#std-text-lcs)
- [`std.text.levenshtein`](#std-text-levenshtein)
- [`std.text.hamming`](#std-text-hamming)
- [`std.text.dice`](#std-text-dice)
- [`std.text.ngram`](#std-text-ngram)

<a id="std-text-regex"></a>
## `std.text.regex`

A small regular-expression engine with iterative matching.

```pkl
import * from std.text.regex
```

### Example

```pkl
import { compile } from std.text.regex

fn main() {
    let re = compile("(\\d+)-(\\d+)").unwrap()
    let hit = re.find("x 10-20 y").unwrap()
    println(hit.text() + " " + hit.group(1).unwrapOr("?"))
    println(re.replace("x1-2y", "[$1:$2]"))
}
```

Output:

```text
10-20 10
x[1:2]y
```

### `enum RegexOp`

One instruction of the compiled program. `RSplit` tries `a` before `b`.

| Variant |
| --- |
| `RChar(cp: int)` |
| `RAny` |
| `RClass(negate: bool, ranges: List<int>)` |
| `RSplit(a: int, b: int)` |
| `RJmp(to: int)` |
| `RSave(slot: int)` |
| `RBegin` |
| `REnd` |
| `RMatch` |

### `enum RegexNode`

A parsed pattern node.

| Variant |
| --- |
| `NChar(cp: int)` |
| `NAny` |
| `NClass(negate: bool, ranges: List<int>)` |
| `NSeq(items: List<RegexNode>)` |
| `NAlt(items: List<RegexNode>)` |
| `NRepeat(body: List<RegexNode>, low: int, high: int, greedy: bool)` |
| `NGroup(body: List<RegexNode>, index: int)` |
| `NBegin` |
| `NEnd` |

### `class Thread`

A pike-VM thread: a program counter plus the capture slots it has filled.

| Member |
| --- |
| `constructor(pc: int, caps: List<int>)` |
| `var pc: int` |
| `var caps: List<int>` |

### `class PatternParser`

Recursive-descent pattern parser. `fail` records the first syntax error.

| Member | Description |
| --- | --- |
| `fn at() -> int` | The scalar at the cursor, or -1 at end. |
| `fn bump() -> int` | Consume and return the scalar at the cursor. |
| `fn digitHere() -> bool` | Whether the cursor is on an ASCII digit. |
| `fn parsePattern() -> RegexNode` | The whole pattern; `fail` is set when input remains unconsumed. |
| `fn parseAlt() -> RegexNode` | `seq ('\|' seq)*`. |
| `fn parseSeq() -> RegexNode` | A run of quantified atoms, stopping at `\|`, `)` or end. |
| `fn parseQuant(atom: RegexNode) -> RegexNode` | An atom plus an optional quantifier. |
| `fn finishQuant(atom: RegexNode, low: int, high: int) -> RegexNode` | Attach `low..high` to `atom`, honoring a trailing lazy `?`. |
| `fn parseAtom() -> RegexNode` | One atom: group, class, anchor, escape, or literal. |
| `fn parseEscape() -> RegexNode` | A non-class escape: a literal scalar, or a class node for `\d`/`\w`/`\s` and their negations. |
| `fn parseEscapeInto(ranges: List<int>) -> int` | Parse the body after a backslash. Returns a literal scalar, -1 when the escape appended intervals to `ranges`, or -2 on an unsupported escape. |
| `fn parseClass() -> RegexNode` | A bracket class. `]` is literal in the first position, and a trailing `-` is literal, matching the common engines. |

Additional signatures:

| Member |
| --- |
| `constructor(pattern: string)` |
| `var bs: List<byte>` |
| `var i: int` |
| `var fail: bool` |
| `var groupCount: int` |

### `class Regex`

A compiled regular expression.

| Member | Description |
| --- | --- |
| `fn groupCount() -> int` | The number of capturing groups (not counting the whole match). |
| `fn add(op: RegexOp) -> int` | Append an op and return its program counter. |
| `fn here() -> int` | The next program counter. |
| `fn patch(pc: int, op: RegexOp)` | Overwrite the op at `pc`. |
| `fn emit(node: RegexNode)` | Emit `node` at the end of the program. |
| `fn emitAlt(items: List<RegexNode>)` | Alternation as a right-leaning chain of splits, left branch first. |
| `fn emitRepeat(body: RegexNode, low: int, high: int, greedy: bool)` | Bounded and unbounded quantifiers, greedy or lazy. |
| `fn addThread(list: List<Thread>, pc: int, pos: int, caps: List<int>, visited: List<bool>, bsLen: int)` | Follow epsilon transitions at `pc`, appending runnable threads in priority order. `bsLen` anchors `$`; `visited` breaks epsilon cycles. |
| `fn matchAt(bs: List<byte>, start: int) -> List<int>?` | Captures for a match starting at byte offset `start`, or `none`. |
| `fn findFrom(text: string, startAt: int) -> Match?` | The leftmost match at or after byte offset `from`; `none` when nothing matches. |
| `fn find(text: string) -> Match?` | The leftmost match; `none` when nothing matches. |
| `fn isMatch(text: string) -> bool` | Whether the pattern matches anywhere in `text`. |
| `fn findAll(text: string) -> List<Match>` | Every non-overlapping match, left to right. An empty match advances one scalar so the scan always terminates. |
| `fn replace(text: string, template: string) -> string` | Replace every match with `template`, where `$0` is the whole match and `$1`.. are groups. A group that did not participate expands to the empty string, and `$` not followed by digits stays literal. |
| `fn split(text: string) -> List<string>` | Split `text` on non-empty matches. An empty match never cuts the text. |

Additional signatures:

| Member |
| --- |
| `constructor(ops: List<RegexOp>, groups: int)` |
| `var ops: List<RegexOp>` |
| `var groups: int` |

### `class Match`

One match: the subject plus the capture-slot offsets.

| Member | Description |
| --- | --- |
| `fn groups() -> int` | The number of capturing groups (not counting the whole match). |
| `fn begin() -> int` | The whole match's start offset in bytes. |
| `fn finish() -> int` | The whole match's end offset in bytes. |
| `fn text() -> string` | The whole match. |
| `fn startOf(i: int) -> int?` | The start offset of group `i`; `none` when the group is out of range or did not participate. |
| `fn endOf(i: int) -> int?` | The end offset of group `i`; `none` when out of range or unmatched. |
| `fn group(i: int) -> string?` | Group `i`'s text; `none` when out of range or unmatched. Group `0` is the whole match. |

Additional signatures:

| Member |
| --- |
| `constructor(source: string, caps: List<int>, groups: int)` |
| `var source: string` |
| `var caps: List<int>` |
| `var total: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyNodes() -> List<RegexNode>` | A typed empty list of nodes. |
| `fn emptyOps() -> List<RegexOp>` | A typed empty list of ops. |
| `fn emptyThreads() -> List<Thread>` | A typed empty list of threads. |
| `fn emptyMatches() -> List<Match>` | A typed empty list of matches. |
| `fn emptyRanges() -> List<int>` | A typed empty list of intervals (flattened low/high pairs). |
| `fn emptyStrings() -> List<string>` | A typed empty list of strings. |
| `fn emptyInts() -> List<int>` | A typed empty list of ints. |
| `fn freshFlags(n: int) -> List<bool>` | `n` false flags. |
| `fn filledSlots(n: int, value: int) -> List<int>` | Fill a capture-slot list with `value`. |
| `fn copyInts(xs: List<int>) -> List<int>` | A copy of `xs`. |
| `fn pushRange(ranges: List<int>, lo: int, hi: int)` | Append the interval `lo..hi` to a flattened range list. |
| `fn inRanges(ranges: List<int>, cp: int) -> bool` | Whether `cp` lies in one of the flattened `ranges` intervals. |
| `fn cpAt(bs: List<byte>, i: int) -> int` | The scalar at byte offset `i`, or the raw byte when the sequence is malformed, or -1 at or beyond the end. |
| `fn stepPos(bs: List<byte>, i: int) -> int` | The offset after the scalar (or byte) at `i`. |
| `fn sliceBytes(s: string, lo: int, hi: int) -> string` | The byte slice `[lo, hi)` of `s`, clamped and safe for any offsets. |
| `fn parseCount(bs: List<byte>, startAt: int) -> int` | Parse a non-negative decimal body of a `{m,n}` quantifier; -1 on overflow. |
| `fn hexScalar(hex: string) -> int` | Whether `hex` (lowercase or uppercase, 1..6 digits) is a valid scalar escape body; the value or -1. |
| `fn expandTemplate(template: string, hit: Match) -> string` | Expand a replacement template against one match. |
| `fn compile(pattern: string) -> Regex?` | Compile `pattern`; `none` on any unsupported or malformed construct. |


<a id="std-text-words"></a>
## `std.text.words`

Tokenize text, normalize whitespace, build vocabularies and frequency tables, and compare word sets.

```pkl
import * from std.text.words
```

### `class WordCount`

A word and how often it occurred.

| Member |
| --- |
| `constructor(word: string, count: int)` |
| `var word: string` |
| `var count: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyStrings() -> List<string>` | A typed empty list of strings. |
| `fn emptyCounts() -> List<WordCount>` | A typed empty list of counts. |
| `fn isTokenByte(b: int) -> bool` | Whether byte `b` ends or separates a token. |
| `fn isSpaceByte(b: int) -> bool` | Whether byte `b` is ASCII whitespace (`space`, `\t`, `\n`, `\r`, `\v`, `\f`). |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn tokens(text: string) -> List<string>` | The tokens of `text`: maximal runs of letters, digits, `_`, and non-ASCII bytes. Case boundaries do not split tokens. |
| `fn splitWhitespace(text: string) -> List<string>` | The whitespace-separated fields of `text` (punctuation stays attached). |
| `fn normalizeSpace(text: string) -> string` | `text` with leading/trailing whitespace removed and every internal whitespace run collapsed to a single space. |
| `fn wordCount(text: string) -> int` | The number of tokens in `text`. |
| `fn lowerWords(words: List<string>) -> List<string>` | `words` with every word lowercased in ASCII; other bytes pass through. |
| `fn lowerAsciiWord(word: string) -> string` | `word` with ASCII `A`-`Z` lowercased; other bytes pass through. |
| `fn compareWords(a: string, b: string) -> int` | A lexicographic comparison of the UTF-8 bytes of `a` and `b`: -1, 0, or 1. |
| `fn sortedCopy(words: List<string>) -> List<string>` | An ascending copy of `words` (insertion sort, so equal words keep their relative order). |
| `fn uniqueSorted(words: List<string>) -> List<string>` | The distinct words of `words`, ascending. |
| `fn countBefore(a: WordCount, b: WordCount) -> bool` | Whether `wordsBefore` sorts before `wordsAfter` in a frequency table: higher count first, then the word ascending. |
| `fn countsOf(words: List<string>) -> List<WordCount>` | The frequency table of `words`: one entry per distinct word, ordered by descending count and then by ascending word. |
| `fn topWords(words: List<string>, n: int) -> List<WordCount>` | The `n` most frequent words of `words`, in frequency-table order; empty when `n <= 0`. |
| `fn joinRange(words: List<string>, lo: int, hi: int) -> string` | `words[lo..hi)` joined with single spaces. |
| `fn ngrams(words: List<string>, n: int) -> List<string>` | Every overlapping n-gram of `words`, each rendered with single spaces; empty when `n < 1` or `n` exceeds the word count. |
| `fn containsWord(words: List<string>, word: string) -> bool` | Whether `a` and `b` share the word `word`. |
| `fn overlapCount(a: List<string>, b: List<string>) -> int` | How many distinct words `a` and `b` share (repetitions count once). |
| `fn jaccard(a: List<string>, b: List<string>) -> float` | The Jaccard similarity of the distinct words of `a` and `b` (`\|A n B\| / \|A u B\|`); two empty inputs score 1.0. |
| `fn dice(a: List<string>, b: List<string>) -> float` | The Dice similarity of the distinct words of `a` and `b` (`2\|A n B\| / (\|A\| + \|B\|)`); two empty inputs score 1.0. |
| `fn renderCount(c: WordCount) -> string` | `(word, count)`. |
| `fn renderCounts(counts: List<WordCount>) -> string` | `[(word, count), ...]`. |


<a id="std-text-search"></a>
## `std.text.search`

Plain substring search and rewriting over UTF-8 text.

```pkl
import * from std.text.search
```

### Functions

| Function | Description |
| --- | --- |
| `fn sliceOf(bs: List<byte>, lo: int, hi: int) -> string` | The bytes `bs[lo..hi)` as a string. |
| `fn matchAt(bs: List<byte>, needle: List<byte>, at: int) -> bool` | Whether `needle` matches `text` at byte offset `at`. |
| `fn indexOf(text: string, needle: string) -> int?` | The first byte offset of `needle`, or `none`; an empty needle matches at 0. |
| `fn lastIndexOf(text: string, needle: string) -> int?` | The last byte offset of `needle`, or `none`; an empty needle matches at the end of the text. |
| `fn contains(text: string, needle: string) -> bool` | Whether `needle` occurs in `text`. |
| `fn countOf(text: string, needle: string) -> int` | The number of non-overlapping matches of `needle` (`0` for an empty needle). |
| `fn findAll(text: string, needle: string) -> List<int>` | The start offsets of every non-overlapping match, ascending. |
| `fn replaceFirst(text: string, needle: string, replacement: string) -> string` | `text` with the first occurrence of `needle` replaced by `replacement` (an empty needle leaves the text unchanged). |
| `fn replaceAll(text: string, needle: string, replacement: string) -> string` | `text` with every non-overlapping occurrence of `needle` replaced (an empty needle leaves the text unchanged). |
| `fn removeAll(text: string, needle: string) -> string` | `text` with every non-overlapping occurrence of `needle` removed. |
| `fn hasPrefix(text: string, prefix: string) -> bool` | Whether `text` starts with `prefix` (an empty prefix always matches). |
| `fn hasSuffix(text: string, suffix: string) -> bool` | Whether `text` ends with `suffix` (an empty suffix always matches). |
| `fn splitOn(text: string, separator: string) -> List<string>` | `text` split at every non-overlapping occurrence of `separator`, keeping empty fields; an empty separator returns a one-element list. |


<a id="std-text-diff"></a>
## `std.text.diff`

Line splitting, LCS-based line diffs, and edit distance.

```pkl
import * from std.text.diff
```

### `class DiffLine`

One diff entry: a two-character tag and the line it applies to.

| Member |
| --- |
| `constructor(tag: string, text: string)` |
| `var tag: string` |
| `var text: string` |

### Functions

| Function | Description |
| --- | --- |
| `fn splitLines(text: string) -> List<string>` | Split `text` into lines at LF, dropping a CR before each LF. |
| `fn hasChanges(diffs: List<DiffLine>) -> bool` | Whether `diffs` contains at least one insertion or deletion. |
| `fn diffLines(before: string, after: string) -> List<DiffLine>` | An LCS line diff between `before` and `after`. |
| `fn formatDiff(diffs: List<DiffLine>) -> string` | `diffs` as `tag + line` records joined with LF (no trailing newline). Tags are `" "` (unchanged), `"- "` (deleted), and `"+ "` (inserted). |
| `fn editDistance(a: string, b: string) -> int` | Levenshtein distance between `a` and `b`, measured in Unicode scalars. |
| `fn scalarsOf(s: string) -> List<int>` | The Unicode scalar values of `s`. |
| `fn orderBlocks(diffs: List<DiffLine>)` | Reorder every changed block so its deletions precede its insertions. |

Additional signatures:

| Function |
| --- |
| `fn lineAt(bs: List<byte>, start: int, end: int) -> string` |
| `fn emptyTable(rows: int, cols: int) -> List<List<int>>` |
| `fn reverse(diffs: List<DiffLine>)` |


<a id="std-text-lcs"></a>
## `std.text.lcs`

Longest common subsequence length over UTF-8 strings.

```pkl
import * from std.text.lcs
```

### Functions

| Function | Description |
| --- | --- |
| `fn minOf2(a: int, b: int) -> int` | The smaller of `a` and `b`. |
| `fn maxBytes(a: string, b: string) -> int` | The longer byte length of `a` and `b`. |
| `fn length(a: string, b: string) -> int` | Length of a longest common subsequence of bytes in `a` and `b`. |
| `fn distance(a: string, b: string) -> int` | Insert/delete edit distance between `a` and `b`. |
| `fn similarity(a: string, b: string) -> int` | LCS similarity as an integer percentage of the longer byte length. |


<a id="std-text-levenshtein"></a>
## `std.text.levenshtein`

Levenshtein and related edit distances over UTF-8 strings.

```pkl
import * from std.text.levenshtein
```

### Functions

| Function | Description |
| --- | --- |
| `fn minOf2(a: int, b: int) -> int` | The smaller of `a` and `b`. |
| `fn minOf3(a: int, b: int, c: int) -> int` | The smallest of `a`, `b`, and `c`. |
| `fn distance(a: string, b: string) -> int` | The Levenshtein distance between `a` and `b`. |
| `fn damerauDistance(a: string, b: string) -> int` | The restricted Damerau-Levenshtein distance (adjacent transpositions cost 1). |
| `fn longerBytes(a: string, b: string) -> int` | The longer of the two byte lengths. |
| `fn similarity(a: string, b: string) -> int` | Edit similarity as an integer percentage of the longer string. |


<a id="std-text-hamming"></a>
## `std.text.hamming`

Byte-oriented Hamming distance.

```pkl
import * from std.text.hamming
```

### Functions

| Function | Description |
| --- | --- |
| `fn distance(a: string, b: string) -> int` | The number of differing byte positions, or `-1` when the lengths differ. |
| `fn similarity(a: string, b: string) -> int` | Hamming similarity as an integer percentage of the common byte length. |


<a id="std-text-dice"></a>
## `std.text.dice`

Sorensen-Dice coefficient over byte bigrams.

```pkl
import * from std.text.dice
```

### Functions

| Function | Description |
| --- | --- |
| `fn bigramCount(s: string) -> int` | The number of byte bigrams in `s` (`len(bytes(s)) - 1`, at least 0). |
| `fn bigrams(s: string) -> List<string>` | Byte bigrams of `s`, in order, each stored as a two-byte string. |
| `fn commonCount(a: string, b: string) -> int` | Number of bigrams common to `a` and `b`, counting multiplicity. |
| `fn coefficientPercent(a: string, b: string) -> int` | Sorensen-Dice coefficient as an integer percentage (0-100). |


<a id="std-text-ngram"></a>
## `std.text.ngram`

Extract byte n-grams.

```pkl
import * from std.text.ngram
```

### Functions

| Function | Description |
| --- | --- |
| `fn count(s: string, n: int) -> int` | The number of n-grams of size `n` in `s`. |
| `fn ngrams(s: string, n: int) -> List<string>` | Contiguous byte n-grams of `s`, in order. |
| `fn bigrams(s: string) -> List<string>` | Contiguous byte bigrams of `s`, in order. |
| `fn trigrams(s: string) -> List<string>` | Contiguous byte trigrams of `s`, in order. |

