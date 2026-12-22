# Math: integers and number theory

Integer arithmetic, radix conversion, sequences, combinatorics, and a seedable random generator.

Modules on this page:

- [`std.math.basic`](#std-math-basic)
- [`std.math.ipow`](#std-math-ipow)
- [`std.math.isqrt`](#std-math-isqrt)
- [`std.math.digits`](#std-math-digits)
- [`std.math.radix`](#std-math-radix)
- [`std.math.roman`](#std-math-roman)
- [`std.math.fibonacci`](#std-math-fibonacci)
- [`std.math.collatz`](#std-math-collatz)
- [`std.math.combinatorics`](#std-math-combinatorics)
- [`std.math.random`](#std-math-random)

<a id="std-math-basic"></a>
## `std.math.basic`

Rounding, classification, and small numeric helpers that the language does not provide as builtins.

```pkl
import * from std.math.basic
```

### Example

```pkl
import { gcd, lcm, floorDiv, floorMod, round } from std.math.basic

fn main() {
    println(str(gcd(18, 24)))
    println(str(lcm(4, 6)))
    println(str(floorDiv(-7, 2)))
    println(str(floorMod(-7, 2)))
    println(str(round(2.5)))
}
```

Output:

```text
6
12
-4
1
3
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `TWO_POW_53` | `float` | `2^53`: every finite f64 at least this large is already an integer. |

### Functions

| Function | Description |
| --- | --- |
| `fn isNan(x: float) -> bool` | `true` when `x` is NaN. |
| `fn isInfinite(x: float) -> bool` | `true` when `x` is `+inf` or `-inf`. |
| `fn isFinite(x: float) -> bool` | `true` when `x` is neither NaN nor infinite. |
| `fn isIntegral(x: float) -> bool` | Whether `x` is an exact integer (and finite). |
| `fn floor(x: float) -> float` | The largest integer not greater than `x`, as a `float`. |
| `fn ceil(x: float) -> float` | The smallest integer not less than `x`, as a `float`. |
| `fn trunc(x: float) -> float` | `x` with its fractional part dropped (rounds toward zero). |
| `fn frac(x: float) -> float` | The fractional part of `x` (`x - trunc(x)`), which has `x`'s sign. |
| `fn round(x: float) -> float` | `x` rounded to the nearest integer, with halves away from zero. |
| `fn sign(x: float) -> int` | `-1`, `0`, or `1` according to `x`'s sign; `0` for both zeroes and NaN. |
| `fn gcd(a: int, b: int) -> int` | The greatest common divisor of `\|a\|` and `\|b\|`; `gcd(0, 0)` is `0`. |
| `fn lcm(a: int, b: int) -> int` | The least common multiple of `\|a\|` and `\|b\|`, or `0` when either is `0`. |
| `fn isqrt(n: int) -> int` | The floor of the square root of `n`, or `0` when `n` is negative. |
| `fn floorDiv(a: int, b: int) -> int` | `a / b` rounded toward negative infinity. `b` must not be `0`. |
| `fn floorMod(a: int, b: int) -> int` | The remainder of `floorDiv(a, b)`; its sign follows `b`. `b` must not be `0`. |


<a id="std-math-ipow"></a>
## `std.math.ipow`

Integer exponentiation.

```pkl
import * from std.math.ipow
```

### Functions

| Function | Description |
| --- | --- |
| `fn pow(base: int, exp: int) -> int` | `base` raised to the non-negative integer power `exp`. |
| `fn isPowerOfTwo(n: int) -> bool` | `true` if `n` is an integer power of two (`n >= 1` and of the form 2^k). |


<a id="std-math-isqrt"></a>
## `std.math.isqrt`

Integer square root.

```pkl
import * from std.math.isqrt
```

### Functions

| Function | Description |
| --- | --- |
| `fn isqrt(n: int) -> int` | Floor of the square root of `n`, or `-1` if `n < 0`. |
| `fn isSquare(n: int) -> bool` | `true` if `n` is a non-negative perfect square. |


<a id="std-math-digits"></a>
## `std.math.digits`

Decimal digit operations on integers.

```pkl
import * from std.math.digits
```

### Functions

| Function | Description |
| --- | --- |
| `fn absVal(n: int) -> int` | The absolute value of `n`. |
| `fn count(n: int) -> int` | The number of decimal digits in `n` (at least 1). |
| `fn sum(n: int) -> int` | The sum of the decimal digits of `n`. |
| `fn toDigits(n: int) -> List<int>` | The decimal digits of `n`, most significant first. |
| `fn fromDigits(ds: List<int>) -> int` | The integer value of a most-significant-first digit list, or `-1` if the list is empty or contains a value outside 0-9. |
| `fn reverse(n: int) -> int` | The reversed integer formed by the decimal digits of `n`, preserving sign. |
| `fn isPalindrome(n: int) -> bool` | `true` if `n` reads the same forward and backward in base 10. |


<a id="std-math-radix"></a>
## `std.math.radix`

Convert integers to and from any base from 2 to 36.

```pkl
import * from std.math.radix
```

### Constants

| Name | Type |
| --- | --- |
| `DIGITS` | `string` |
| `DIGITS_UPPER` | `string` |

### Functions

| Function | Description |
| --- | --- |
| `fn validBase(base: int) -> bool` | Whether `base` is a supported radix (2 through 36). |
| `fn digitValue(cp: int) -> int` | The value of a digit character, upper or lower case; `-1` when it is not a digit. |
| `fn magnitudeDigits(n: int, base: int) -> List<int>` | The magnitude of `n` as digits in `base`, least significant first. |
| `fn renderDigits(digits: List<int>, alphabet: string, negative: bool, width: int) -> string` | `magnitudeDigits` rendered with `alphabet`, padded with `0` to `width`. |
| `fn toBase(n: int, base: int) -> string?` | `n` in `base` with lower-case digits; `none` when `base` is outside 2..36. |
| `fn toBaseUpper(n: int, base: int) -> string?` | `n` in `base` with upper-case digits; `none` when `base` is outside 2..36. |
| `fn toBasePadded(n: int, base: int, width: int) -> string?` | `n` in `base` padded with leading `0` digits to `width` characters (excluding the sign); `none` when `base` is outside 2..36. |
| `fn fromBase(text: string, base: int) -> int?` | The value of `text` read in `base`; `none` when `base` is outside 2..36, the text is empty or a lone `-`, or a character is not a digit of `base`. |
| `fn binary(n: int) -> string` | `n` in binary with no prefix and a leading `-` for negative values. |
| `fn octal(n: int) -> string` | `n` in octal with no prefix and a leading `-` for negative values. |
| `fn hexOf(n: int) -> string` | `n` in lower-case hexadecimal with no prefix and a leading `-` for negative values. |
| `fn fromBinary(text: string) -> int?` | The value of a binary literal with no prefix. |
| `fn fromOctal(text: string) -> int?` | The value of an octal literal with no prefix. |
| `fn fromHex(text: string) -> int?` | The value of a hexadecimal literal with no prefix. |
| `fn parsePrefixed(text: string) -> int?` | Parse a literal with an optional `0b`, `0o`, or `0x` prefix (in either case), defaulting to base 10; `none` when the digits do not fit the base. |
| `fn sliceFrom(bs: List<byte>, lo: int) -> string` | The bytes `bs[lo..]` as a string. |
| `fn digitCount(n: int, base: int) -> int?` | The number of digits `n` needs in `base`, ignoring the sign (`0` needs one digit); `none` when `base` is outside 2..36. |
| `fn bitLength(n: int) -> int` | The number of binary digits in the magnitude of `n` (0 for 0, so `bitLength(0) == 0`). |


<a id="std-math-roman"></a>
## `std.math.roman`

Roman numeral conversion with subtractive notation.

```pkl
import * from std.math.roman
```

### Functions

| Function | Description |
| --- | --- |
| `fn tokenValues() -> List<int>` | Numeric values of the roman tokens, largest first. |
| `fn tokenTexts() -> List<string>` | Roman tokens matching `tokenValues`, including the subtractive pairs. |
| `fn matchesAt(text: List<byte>, token: string, at: int) -> bool` | Whether `text` matches the bytes of `token` starting at `at`. |
| `fn spell(n: int) -> string` | The canonical Roman spelling of `n` in 1..3999 (empty otherwise). |
| `fn toRoman(n: int) -> string?` | The Roman numeral for `n`, or `none` when `n` is outside 1..3999. |
| `fn fromRoman(text: string) -> int?` | The value of canonical Roman numeral `text`, or `none` when it is not one. |
| `fn isRoman(text: string) -> bool` | Whether `text` is a canonical Roman numeral in the supported range. |


<a id="std-math-fibonacci"></a>
## `std.math.fibonacci`

Fibonacci numbers.

```pkl
import * from std.math.fibonacci
```

### Functions

| Function | Description |
| --- | --- |
| `fn fib(n: int) -> int` | The `n`th Fibonacci number, or `-1` if `n < 0`. |
| `fn sequence(n: int) -> List<int>` | The first `n` Fibonacci numbers, starting at `fib(0)`. Returns an empty list if `n <= 0`. |
| `fn isFib(n: int) -> bool` | `true` if `n` is a Fibonacci number (non-negative). |


<a id="std-math-collatz"></a>
## `std.math.collatz`

Collatz (3n + 1) sequence utilities.

```pkl
import * from std.math.collatz
```

### Functions

| Function | Description |
| --- | --- |
| `fn steps(n: int) -> int` | The number of Collatz steps from `n` to reach 1, or `-1` if `n < 1`. |
| `fn sequence(n: int) -> List<int>` | The Collatz sequence starting at `n` and ending at 1, inclusive. Returns an empty list if `n < 1`. |
| `fn peak(n: int) -> int` | The maximum value reached in the Collatz sequence starting at `n`, or `-1` if `n < 1`. |


<a id="std-math-combinatorics"></a>
## `std.math.combinatorics`

Factorials, binomial and multinomial coefficients, permutations, Catalan and Bell numbers, derangements, and Stirling numbers.

```pkl
import * from std.math.combinatorics
```

### Functions

| Function | Description |
| --- | --- |
| `fn factorial(n: int) -> int?` | `n` factorial; `none` for a negative `n`. |
| `fn binomial(n: int, k: int) -> int?` | The binomial coefficient `C(n, k)` (`n` choose `k`); `none` when `n < 0`, `k < 0`, or `k > n`. |
| `fn permutations(n: int, k: int) -> int?` | The number of ordered arrangements `P(n, k) = n! / (n - k)!`; `none` when `n < 0`, `k < 0`, or `k > n`. |
| `fn multinomial(parts: List<int>) -> int?` | The multinomial coefficient `(sum parts)! / product(part!)`; `none` when any part is negative. |
| `fn catalan(n: int) -> int?` | The `n`-th Catalan number `C(2n, n) / (n + 1)`; `none` for a negative `n`. |
| `fn derangements(n: int) -> int?` | The number of derangements of `n` items (permutations with no fixed point); `none` for a negative `n`. |
| `fn stirlingSecond(n: int, k: int) -> int?` | The Stirling number of the second kind `S(n, k)`, the number of ways to partition `n` items into `k` non-empty blocks; `none` when `n < 0`, `k < 0`, or `k > n`. |
| `fn stirlingFirst(n: int, k: int) -> int?` | The unsigned Stirling number of the first kind `c(n, k)`, the number of permutations of `n` items with exactly `k` cycles; `none` when `n < 0`, `k < 0`, or `k > n`. |
| `fn bell(n: int) -> int?` | The `n`-th Bell number, the number of partitions of an `n`-element set (`sum of S(n, k)`); `none` for a negative `n`. |
| `fn partitionCount(n: int) -> int?` | The number of integer partitions of `n` (`p(n)`), counting unordered sums of positive integers; `none` for a negative `n`. |


<a id="std-math-random"></a>
## `std.math.random`

A deterministic, seedable xorshift32 generator and helpers.

```pkl
import * from std.math.random
```

### Constants

| Name | Type | Description |
| --- | --- | --- |
| `MASK` | `int` | 32-bit mask used after every shift. |
| `ZERO_STATE` | `int` | The all-zero xorshift state, replaced on construction. |

### `class Rng`

A deterministic pseudo-random generator with private 32-bit state.

| Member | Description |
| --- | --- |
| `constructor(seed: int)` | Seed the generator; the same seed always replays the same sequence. |
| `fn nextU32() -> int` | The next value in `0 .. 2^32 - 1`. |
| `fn nextInt() -> int` | The next value in `0 .. 2^31 - 1`. |
| `fn nextRange(lo: int, hi: int) -> int` | A value in `lo .. hi - 1`; an empty range returns `lo`. |
| `fn nextBool() -> bool` | A fair coin (the high bit of the next word). |
| `fn nextFloat() -> float` | A value in `[0, 1)` with `2^-32` granularity. |
| `fn snapshot() -> int` | A fresh copy of the internal state (for save/restore experiments). |
| `fn restore(state: int)` | Restore a state produced by `snapshot`. |

Additional signatures:

| Member |
| --- |
| `var state: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn shuffle<T>(rng: Rng, xs: List<T>)` | Shuffle `xs` in place with Fisher-Yates; deterministic for a given `rng`. |
| `fn choice<T>(rng: Rng, xs: List<T>) -> T?` | One element of `xs`, or `none` when it is empty. |
| `fn seedOf(text: string) -> int` | A deterministic 32-bit seed derived from the bytes of `text` (FNV-1a). |
| `fn mix32(seed: int) -> int` | SplitMix-style avalanche: spreads nearby seeds across the 32-bit space. |

