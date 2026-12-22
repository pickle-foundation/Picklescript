# Math: vectors, geometry, and exact values

Vectors, matrices, planar geometry, complex numbers, polynomials, fractions, interpolation, statistics, and primes.

Modules on this page:

- [`std.math.vector`](#std-math-vector)
- [`std.math.matrix`](#std-math-matrix)
- [`std.math.geometry`](#std-math-geometry)
- [`std.math.complex`](#std-math-complex)
- [`std.math.polynomial`](#std-math-polynomial)
- [`std.math.fraction`](#std-math-fraction)
- [`std.math.interpolation`](#std-math-interpolation)
- [`std.math.statistics`](#std-math-statistics)
- [`std.math.prime`](#std-math-prime)

<a id="std-math-vector"></a>
## `std.math.vector`

Dense float vectors.

```pkl
import * from std.math.vector
```

### Example

```pkl
import { add, dot, norm, render } from std.math.vector

fn main() {
    let a = [1.0, 2.0, 3.0]
    let b = [4.0, 5.0, 6.0]
    println(render(add(a, b).unwrapOr([])))
    println(str(dot(a, b).unwrapOr(0.0)))
    println(str(norm(a)))
}
```

Output:

```text
[5, 7, 9]
32
3.7416573867739413
```

### Functions

| Function | Description |
| --- | --- |
| `fn emptyVec() -> List<float>` | A typed empty vector. |
| `fn fabs(x: float) -> float` | The absolute value of `x`. |
| `fn sqrt(x: float) -> float` | The square root of `x` by Newton's method (fixed 64 halvings); returns 0 for `x <= 0`, including the negative case. |
| `fn length(v: List<float>) -> int` | The number of components. |
| `fn isEmpty(v: List<float>) -> bool` | Whether the vector has no components. |
| `fn copyOf(v: List<float>) -> List<float>` | An independent copy of `v`. |
| `fn zeros(n: int) -> List<float>?` | A vector of `n` zeros; `none` when `n` is negative. |
| `fn ones(n: int) -> List<float>?` | A vector of `n` ones; `none` when `n` is negative. |
| `fn get(v: List<float>, i: int) -> float?` | Component `i`; `none` when out of range. |
| `fn add(a: List<float>, b: List<float>) -> List<float>?` | The component-wise sum; `none` when the lengths differ. |
| `fn sub(a: List<float>, b: List<float>) -> List<float>?` | The component-wise difference; `none` when the lengths differ. |
| `fn scale(v: List<float>, k: float) -> List<float>` | Every component multiplied by `k`. |
| `fn sum(v: List<float>) -> float` | The sum of the components; 0 for the empty vector. |
| `fn dot(a: List<float>, b: List<float>) -> float?` | The dot product; `none` when the lengths differ. |
| `fn cross(a: List<float>, b: List<float>) -> List<float>?` | The 3D cross product; `none` unless both vectors have three components. |
| `fn normSquared(v: List<float>) -> float` | The squared magnitude; 0 for the empty vector. |
| `fn norm(v: List<float>) -> float` | The magnitude (`sqrt(normSquared(v))`). |
| `fn distanceSquared(a: List<float>, b: List<float>) -> float?` | The squared distance between two points; `none` when the lengths differ. |
| `fn distance(a: List<float>, b: List<float>) -> float?` | The distance between two points; `none` when the lengths differ. |
| `fn normalize(v: List<float>) -> List<float>?` | A unit vector in the same direction; `none` for an empty or zero vector. |
| `fn blend(a: List<float>, b: List<float>, t: float) -> List<float>?` | The component-wise linear blend `a + (b - a) * t` (extrapolates outside `[0, 1]`); `none` when the lengths differ. |
| `fn approxEq(a: List<float>, b: List<float>, eps: float) -> bool` | Whether `a` and `b` have the same length and every component differs by at most `eps` in absolute value. |
| `fn render(v: List<float>) -> string` | A compact rendering: `[1, 2, 3]`. |


<a id="std-math-matrix"></a>
## `std.math.matrix`

Dense row-major float matrices.

```pkl
import * from std.math.matrix
```

### Example

```pkl
import { identity, mul, determinant, render } from std.math.matrix

fn main() {
    let m = identity(2).unwrap()
    println(render(mul(m, [[2.0, 3.0], [4.0, 5.0]]).unwrapOr([])))
    println(str(determinant([[2.0, 3.0], [4.0, 5.0]]).unwrapOr(0.0)))
}
```

Output:

```text
[[2, 3], [4, 5]]
-2
```

### Functions

| Function | Description |
| --- | --- |
| `fn emptyRows() -> List<List<float>>` | A typed empty row list. |
| `fn emptyCells() -> List<float>` | A typed empty cell list. |
| `fn fabs(x: float) -> float` | The absolute value of `x`. |
| `fn rowCount(m: List<List<float>>) -> int` | The number of rows. |
| `fn colCount(m: List<List<float>>) -> int` | The number of columns (0 for the empty matrix). |
| `fn isRectangular(rows: List<List<float>>) -> bool` | Whether every row has the same length. |
| `fn fromRows(rows: List<List<float>>) -> List<List<float>>?` | A matrix from row lists; `none` when the rows are ragged. |
| `fn copyOf(m: List<List<float>>) -> List<List<float>>` | A deep copy of `m`. |
| `fn zeros(rows: int, cols: int) -> List<List<float>>?` | A `rows` x `cols` matrix of zeros; `none` when either dimension is negative. |
| `fn identity(n: int) -> List<List<float>>?` | The `n` x `n` identity matrix; `none` when `n` is negative. |
| `fn isSquare(m: List<List<float>>) -> bool` | Whether `m` is square. |
| `fn get(m: List<List<float>>, r: int, c: int) -> float?` | Element `(r, c)`; `none` when out of range. |
| `fn transpose(m: List<List<float>>) -> List<List<float>>?` | The transpose; `none` when `m` is ragged. |
| `fn add(a: List<List<float>>, b: List<List<float>>) -> List<List<float>>?` | The element-wise sum; `none` when the shapes differ. |
| `fn sub(a: List<List<float>>, b: List<List<float>>) -> List<List<float>>?` | The element-wise difference; `none` when the shapes differ. |
| `fn scale(m: List<List<float>>, k: float) -> List<List<float>>` | Every element multiplied by `k`. |
| `fn mul(a: List<List<float>>, b: List<List<float>>) -> List<List<float>>?` | The matrix product `a * b`; `none` when the inner dimensions differ. |
| `fn trace(m: List<List<float>>) -> float` | The sum of the main diagonal; 0 for the empty matrix. |
| `fn determinant(m: List<List<float>>) -> float?` | The determinant via Gaussian elimination with partial pivoting; `none` when `m` is not square. The determinant of the empty matrix is 1. |
| `fn inverse(m: List<List<float>>) -> List<List<float>>?` | The inverse via Gauss-Jordan elimination with partial pivoting; `none` when `m` is not square or is singular. |
| `fn approxEq(a: List<List<float>>, b: List<List<float>>, eps: float) -> bool` | Whether `a` and `b` have the same shape and element-wise difference within `eps` (absolute). |
| `fn render(m: List<List<float>>) -> string` | A compact rendering: `[[1, 0], [0, 1]]`. |


<a id="std-math-geometry"></a>
## `std.math.geometry`

Planar geometry over float: points, segments, triangles, polygons, and bounds.

```pkl
import * from std.math.geometry
```

### `class Point`

A point (or vector) in the plane.

| Member |
| --- |
| `constructor(x: float, y: float)` |
| `var x: float` |
| `var y: float` |

### `class Bounds`

An axis-aligned rectangle.

| Member | Description |
| --- | --- |
| `fn width() -> float` | The horizontal extent. |
| `fn height() -> float` | The vertical extent. |
| `fn center() -> Point` | The centre of the rectangle. |
| `fn contains(p: Point) -> bool` | Whether `p` lies inside or on the rectangle. |

Additional signatures:

| Member |
| --- |
| `constructor(minX: float, minY: float, maxX: float, maxY: float)` |
| `var minX: float` |
| `var minY: float` |
| `var maxX: float` |
| `var maxY: float` |

### Functions

| Function | Description |
| --- | --- |
| `fn emptyPoints() -> List<Point>` | A typed empty list of points. |
| `fn fabs(x: float) -> float` | The absolute value of `x`. |
| `fn fmin(a: float, b: float) -> float` | The smaller of `a` and `b`. |
| `fn fmax(a: float, b: float) -> float` | The larger of `a` and `b`. |
| `fn sqrt(x: float) -> float` | The square root of `x` by Newton's method (fixed 64 halvings); returns 0 for `x <= 0`. |
| `fn point(x: float, y: float) -> Point` | The point `(x, y)`. |
| `fn origin() -> Point` | The origin `(0, 0)`. |
| `fn add(a: Point, b: Point) -> Point` | `a + b`. |
| `fn sub(a: Point, b: Point) -> Point` | `a - b`. |
| `fn scale(p: Point, k: float) -> Point` | `p` scaled by `k`. |
| `fn neg(p: Point) -> Point` | `(-x, -y)`. |
| `fn dot(a: Point, b: Point) -> float` | The dot product. |
| `fn cross(a: Point, b: Point) -> float` | The z component of the 3D cross product (`a.x * b.y - a.y * b.x`); positive when `b` is counter-clockwise from `a`. |
| `fn normSquared(p: Point) -> float` | The squared length of `p`. |
| `fn norm(p: Point) -> float` | The length of `p`. |
| `fn distanceSquared(a: Point, b: Point) -> float` | The squared distance between `a` and `b`. |
| `fn distance(a: Point, b: Point) -> float` | The distance between `a` and `b`. |
| `fn normalize(p: Point) -> Point?` | A unit vector in the direction of `p`; `none` for the zero vector. |
| `fn midpoint(a: Point, b: Point) -> Point` | The midpoint of `a` and `b`. |
| `fn lerp(a: Point, b: Point, t: float) -> Point` | The point a fraction `t` of the way from `a` to `b` (extrapolating outside `[0, 1]`). |
| `fn perp(p: Point) -> Point` | `p` rotated 90 degrees counter-clockwise. |
| `fn rotate(p: Point, cosT: float, sinT: float) -> Point` | `p` rotated by the angle whose cosine and sine are given. |
| `fn equals(a: Point, b: Point) -> bool` | Whether `a` and `b` have exactly the same coordinates. |
| `fn approxEq(a: Point, b: Point, eps: float) -> bool` | Whether every coordinate differs by at most `eps`. |
| `fn render(p: Point) -> string` | `(x, y)`. |
| `fn renderAll(pts: List<Point>) -> string` | `[(x, y), ...]`. |
| `fn renderBounds(b: Bounds) -> string` | `[minX, minY, maxX, maxY]`. |
| `fn orient(a: Point, b: Point, c: Point) -> int` | The turn direction of `a -> b -> c`: 1 counter-clockwise, -1 clockwise, and 0 when the three points are collinear. |
| `fn isCollinear(a: Point, b: Point, c: Point) -> bool` | Whether `a`, `b`, and `c` lie on one line. |
| `fn onSegment(a: Point, b: Point, p: Point) -> bool` | Whether `p` lies on the segment `a`-`b` (including the endpoints). |
| `fn segmentsIntersect(a: Point, b: Point, c: Point, d: Point) -> bool` | Whether the segments `a`-`b` and `c`-`d` share at least one point. |
| `fn lineIntersection(a: Point, b: Point, c: Point, d: Point) -> Point?` | The intersection of the infinite lines through `a`-`b` and `c`-`d`; `none` when the lines are parallel (or coincident). |
| `fn segmentIntersection(a: Point, b: Point, c: Point, d: Point) -> Point?` | The single point where the segments `a`-`b` and `c`-`d` cross; `none` when they do not cross at a unique point (disjoint, parallel, or overlapping collinearly). |
| `fn distanceToLine(p: Point, a: Point, b: Point) -> float?` | The distance from `p` to the infinite line through `a`-`b`; `none` when `a` and `b` coincide. |
| `fn closestPointOnSegment(p: Point, a: Point, b: Point) -> Point` | The point of the segment `a`-`b` closest to `p`; `a` when the segment is degenerate. |
| `fn distanceToSegment(p: Point, a: Point, b: Point) -> float` | The distance from `p` to the segment `a`-`b`. |
| `fn signedArea2(a: Point, b: Point, c: Point) -> float` | Twice the signed area of the triangle `a`, `b`, `c`: positive when the points turn counter-clockwise. |
| `fn triangleArea(a: Point, b: Point, c: Point) -> float` | The area of the triangle `a`, `b`, `c`. |
| `fn triangleCentroid(a: Point, b: Point, c: Point) -> Point` | The centroid of the triangle `a`, `b`, `c`. |
| `fn polygonSignedArea(pts: List<Point>) -> float` | The signed area of a polygon (positive for counter-clockwise vertices); 0 below three vertices. |
| `fn polygonArea(pts: List<Point>) -> float` | The area of a polygon; 0 below three vertices. |
| `fn polygonPerimeter(pts: List<Point>) -> float` | The length of the polygon's boundary; 0 below two vertices. |
| `fn polygonCentroid(pts: List<Point>) -> Point?` | The centroid (area centre) of a polygon; `none` below three vertices or when the polygon has zero area. |
| `fn isConvex(pts: List<Point>) -> bool` | Whether the polygon is strictly convex (no collinear corner and every turn in the same direction); false below three vertices. |
| `fn isOnBoundary(pts: List<Point>, p: Point) -> bool` | Whether `p` lies on one of the polygon's edges. |
| `fn containsPoint(pts: List<Point>, p: Point) -> bool` | Whether `p` lies inside or on the polygon (ray casting with an explicit boundary test); false below three vertices. |
| `fn boundsOf(pts: List<Point>) -> Bounds?` | The axis-aligned bounds of a non-empty point list; `none` when empty. |
| `fn samePoint(p: Point, q: Point) -> bool` | Whether `p` and `q` have the same coordinates. |
| `fn sortPoints(pts: List<Point>)` | `pts` sorted by `x`, then by `y`, in place (insertion sort). |
| `fn convexHull(pts: List<Point>) -> List<Point>` | The counter-clockwise convex hull of `pts` (monotone chain), without a repeated closing vertex. Collinear points are dropped from the edges; a fully collinear set reduces to its two extreme points, and fewer than three distinct points are returned as they are. |


<a id="std-math-complex"></a>
## `std.math.complex`

Complex numbers over float.

```pkl
import * from std.math.complex
```

### `class Complex`

A complex number `re + im * i`.

| Member |
| --- |
| `constructor(re: float, im: float)` |
| `var re: float` |
| `var im: float` |

### Functions

| Function | Description |
| --- | --- |
| `fn fabs(x: float) -> float` | The absolute value of `x`. |
| `fn sqrt(x: float) -> float` | The square root of `x` by Newton's method (fixed 64 halvings); returns 0 for `x <= 0`. |
| `fn zero() -> Complex` | `0 + 0i`. |
| `fn one() -> Complex` | `1 + 0i`. |
| `fn imaginaryUnit() -> Complex` | `0 + 1i`. |
| `fn add(a: Complex, b: Complex) -> Complex` | `a + b`. |
| `fn sub(a: Complex, b: Complex) -> Complex` | `a - b`. |
| `fn mul(a: Complex, b: Complex) -> Complex` | `a * b`. |
| `fn div(a: Complex, b: Complex) -> Complex?` | `a / b`; `none` when `b` is zero. |
| `fn neg(a: Complex) -> Complex` | `-a`. |
| `fn conj(a: Complex) -> Complex` | The complex conjugate `re - im * i`. |
| `fn scale(a: Complex, k: float) -> Complex` | `a` scaled by the real factor `k`. |
| `fn normSquared(a: Complex) -> float` | The squared magnitude `re^2 + im^2`. |
| `fn magnitude(a: Complex) -> float` | The magnitude `\|a\|`. |
| `fn equals(a: Complex, b: Complex) -> bool` | Whether both parts are exactly equal. |
| `fn approxEq(a: Complex, b: Complex, eps: float) -> bool` | Whether both parts differ by at most `eps`. |
| `fn render(a: Complex) -> string` | `real` when the imaginary part is zero, and `(re, im)` otherwise. |


<a id="std-math-polynomial"></a>
## `std.math.polynomial`

Polynomials with int coefficients.

```pkl
import * from std.math.polynomial
```

### Functions

| Function | Description |
| --- | --- |
| `fn zero() -> List<int>` | The zero polynomial. |
| `fn one() -> List<int>` | The constant polynomial `1`. |
| `fn constant(c: int) -> List<int>` | The constant polynomial `c` (the zero list when `c == 0`). |
| `fn trim(p: List<int>) -> List<int>` | Drop trailing zero coefficients from `p`. |
| `fn of(values: List<int>) -> List<int>` | A polynomial from ascending-degree coefficients, canonicalized. |
| `fn monomial(c: int, degree: int) -> List<int>` | `c * x^degree`. |
| `fn degree(p: List<int>) -> int` | The highest exponent with a non-zero coefficient (`-1` for zero). |
| `fn coeffAt(p: List<int>, i: int) -> int` | The coefficient of `x^i` (`0` outside the list). |
| `fn leading(p: List<int>) -> int` | The coefficient of the highest term (`0` for zero). |
| `fn isZero(p: List<int>) -> bool` | Whether `p` is the zero polynomial. |
| `fn add(a: List<int>, b: List<int>) -> List<int>` | `a + b`. |
| `fn sub(a: List<int>, b: List<int>) -> List<int>` | `a - b`. |
| `fn neg(a: List<int>) -> List<int>` | `-a`. |
| `fn scale(a: List<int>, k: int) -> List<int>` | `a * k`. |
| `fn mul(a: List<int>, b: List<int>) -> List<int>` | `a * b`. |
| `fn evaluate(p: List<int>, x: int) -> int` | `p(x)` by Horner's rule. |
| `fn derivative(p: List<int>) -> List<int>` | The formal derivative. |
| `fn fromRoots(roots: List<int>) -> List<int>` | `(x - r0) * (x - r1) * ...` (the monic polynomial with these roots). |
| `fn equals(a: List<int>, b: List<int>) -> bool` | Whether `a` and `b` have the same canonical coefficients. |
| `fn absOf(c: int) -> int` | The absolute value of `c`. |
| `fn render(p: List<int>) -> string` | `p` in descending order (`"0"` for the zero polynomial). |


<a id="std-math-fraction"></a>
## `std.math.fraction`

Exact rational numbers.

```pkl
import * from std.math.fraction
```

### Example

```pkl
import { make, add, render } from std.math.fraction

fn main() {
    let a = make(1, 2).unwrap()
    let b = make(1, 3).unwrap()
    println(render(add(a, b)))
}
```

Output:

```text
5/6
```

### `class Fraction`

A rational number in reduced form.

| Member |
| --- |
| `constructor(n: int, d: int)` |
| `var num: int` |
| `var den: int` |

### Functions

| Function | Description |
| --- | --- |
| `fn absInt(n: int) -> int` | The absolute value of `n`. |
| `fn gcdInt(a: int, b: int) -> int` | The greatest common divisor of `a` and `b` (both taken as absolute values); `gcdInt(0, 0)` is 0. |
| `fn numOf(f: Fraction) -> int` | The numerator of `f`. |
| `fn denOf(f: Fraction) -> int` | The denominator of `f` (always positive for canonical values). |
| `fn make(n: int, d: int) -> Fraction?` | A canonical fraction with denominator `d`; `none` when `d` is zero. |
| `fn fromInt(n: int) -> Fraction` | The integer `n` as a fraction. |
| `fn isDigitByte(b: int) -> bool` | Whether `b` is an ASCII digit. |
| `fn parse(s: string) -> Fraction?` | Parse `"n"`, `"-n"`, `"n/d"`, or `"-n/d"`; `none` on any other shape, including a zero denominator. Whitespace is not accepted. |
| `fn add(a: Fraction, b: Fraction) -> Fraction` | `a + b`. |
| `fn sub(a: Fraction, b: Fraction) -> Fraction` | `a - b`. |
| `fn mul(a: Fraction, b: Fraction) -> Fraction` | `a * b`. |
| `fn div(a: Fraction, b: Fraction) -> Fraction?` | `a / b`; `none` when `b` is zero. |
| `fn neg(a: Fraction) -> Fraction` | `-a`. |
| `fn absOf(a: Fraction) -> Fraction` | `\|a\|`. |
| `fn inverse(a: Fraction) -> Fraction?` | `1/a`; `none` when `a` is zero. |
| `fn compare(a: Fraction, b: Fraction) -> int` | -1, 0, or 1 according to whether `a` is less than, equal to, or greater than `b`. |
| `fn equals(a: Fraction, b: Fraction) -> bool` | Whether `a` and `b` are the same rational number. |
| `fn isZero(a: Fraction) -> bool` | Whether `a` is zero. |
| `fn isInteger(a: Fraction) -> bool` | Whether `a` is an integer. |
| `fn isNegative(a: Fraction) -> bool` | Whether `a` is negative. |
| `fn toFloat(a: Fraction) -> float` | The nearest `float` value of `a`. |
| `fn render(a: Fraction) -> string` | `"n/d"`, or `"n"` for an integer. |


<a id="std-math-interpolation"></a>
## `std.math.interpolation`

Linear, smoothstep, and related float interpolation helpers.

```pkl
import * from std.math.interpolation
```

### Functions

| Function | Description |
| --- | --- |
| `fn lerp(a: float, b: float, t: float) -> float` | Linear interpolation between `a` and `b`; `t = 0` is `a`, `t = 1` is `b`. |
| `fn inverseLerp(a: float, b: float, v: float) -> float` | The `t` that produces `v` between `a` and `b`; 0 when `a == b`. |
| `fn clamp01(t: float) -> float` | Clamp `t` to `[0, 1]`. |
| `fn step(edge: float, x: float) -> float` | A hard step: 0 below `edge`, 1 at or above it. |
| `fn smoothstep(edge0: float, edge1: float, x: float) -> float` | Cubic Hermite smoothstep from `edge0` to `edge1`; 0 when the edges coincide. |
| `fn smootherstep(edge0: float, edge1: float, x: float) -> float` | Quintic Hermite smoothstep (zero first and second derivatives at the ends); 0 when the edges coincide. |
| `fn easeInQuad(t: float) -> float` | Quadratic ease-in on a clamped `t`. |
| `fn easeOutQuad(t: float) -> float` | Quadratic ease-out on a clamped `t`. |
| `fn easeInOutQuad(t: float) -> float` | Quadratic ease-in-out on a clamped `t`. |
| `fn easeInCubic(t: float) -> float` | Cubic ease-in on a clamped `t`. |
| `fn easeOutCubic(t: float) -> float` | Cubic ease-out on a clamped `t`. |
| `fn easeInOutCubic(t: float) -> float` | Cubic ease-in-out on a clamped `t`. |
| `fn bilerp(v00: float, v10: float, v01: float, v11: float, tx: float, ty: float) -> float` | Bilinear blend of the four corners `v00`, `v10`, `v01`, `v11`, where the first index selects `x` and the second `y`. |
| `fn trilerp( v000: float, v100: float, v010: float, v110: float, v001: float, v101: float, v011: float, v111: float, tx: float, ty: float, tz: float, ) -> float` | Trilinear blend of the eight corners, where the first index selects `x`, the second `y`, and the third `z`. |
| `fn bezier2(a: float, b: float, c: float, t: float) -> float` | Quadratic Bezier at `t` with control points `a`, `b`, `c`. |
| `fn bezier3(a: float, b: float, c: float, d: float, t: float) -> float` | Cubic Bezier at `t` with control points `a`, `b`, `c`, `d`. |
| `fn catmullRom(p0: float, p1: float, p2: float, p3: float, t: float) -> float` | Catmull-Rom spline at `t` on the segment between `p1` and `p2`, with `p0` and `p3` as the neighboring samples. `t = 0` is `p1`, `t = 1` is `p2`. |
| `fn remap(v: float, inMin: float, inMax: float, outMin: float, outMax: float) -> float` | Map `v` from the input range to the output range, extrapolating outside the input range. An empty input range yields `outMin`. |
| `fn remapClamped(v: float, inMin: float, inMax: float, outMin: float, outMax: float) -> float` | Like `remap`, but clamp `v` to the input range first. |
| `fn linear(xs: List<float>, t: float) -> float?` | Interpolate a sample list at `t` in `[0, 1]` (clamped), treating the samples as evenly spaced from the first to the last. `none` for an empty list. |


<a id="std-math-statistics"></a>
## `std.math.statistics`

Descriptive statistics over `List<float>`.

```pkl
import * from std.math.statistics
```

### Functions

| Function | Description |
| --- | --- |
| `fn emptyFloats() -> List<float>` | A typed empty `List<float>`. |
| `fn sortedCopy(xs: List<float>) -> List<float>` | A stable ascending copy of `xs` (insertion sort, so equal values keep their relative order and the input is untouched). |
| `fn sum(xs: List<float>) -> float` | The arithmetic sum; `0.0` for an empty list. |
| `fn mean(xs: List<float>) -> float?` | The arithmetic mean; `none` for an empty list. |
| `fn minOf(xs: List<float>) -> float?` | The smallest value; `none` for an empty list. |
| `fn maxOf(xs: List<float>) -> float?` | The largest value; `none` for an empty list. |
| `fn span(xs: List<float>) -> float?` | `max - min`; `none` for an empty list (a single value spans 0). |
| `fn median(xs: List<float>) -> float?` | The middle value of the sorted sample; the mean of the two middle values when the count is even. `none` for an empty list. |
| `fn mode(xs: List<float>) -> float?` | The most frequent value; ties resolve to the smallest value. `none` for an empty list. |
| `fn variance(xs: List<float>) -> float?` | The population variance (divide by `n`); `none` for an empty list. |
| `fn sampleVariance(xs: List<float>) -> float?` | The unbiased sample variance (Bessel's correction, divide by `n - 1`); `none` when there are fewer than two values. |
| `fn stddev(xs: List<float>) -> float?` | The population standard deviation; `none` for an empty list. |
| `fn sampleStddev(xs: List<float>) -> float?` | The sample standard deviation; `none` when there are fewer than two values. |
| `fn percentile(xs: List<float>, p: float) -> float?` | The `p`-th percentile with linear interpolation between ranks; `p` is clamped to `[0, 100]`. `none` for an empty list. |
| `fn normalize(xs: List<float>) -> List<float>` | Min-max scaling to `[0, 1]`: the smallest value maps to `0.0` and the largest to `1.0`. Empty stays empty, and an all-equal sample maps to zeros (there is no range to stretch). |
| `fn cumulativeSums(xs: List<float>) -> List<float>` | Running totals: element `i` is the sum of `xs[0..=i]`; empty stays empty. |
| `fn sqrt(x: float) -> float?` | The float square root; `none` for a negative argument, `0.0` for `0.0`, and NaN for NaN. The argument is scaled by powers of four into `[0.25, 4]` (exact in binary floating point), solved with Newton's method there, and scaled back, so both very large and very small magnitudes converge in a handful of steps. The result is accurate to within a few ulps. |


<a id="std-math-prime"></a>
## `std.math.prime`

Primality, sieving, factorization, and arithmetic functions defined through factorization.

```pkl
import * from std.math.prime
```

### Functions

| Function | Description |
| --- | --- |
| `fn emptyInts() -> List<int>` | A typed empty list of integers. |
| `fn gcdInt(a: int, b: int) -> int` | The greatest common divisor of `\|a\|` and `\|b\|`; `0` when both are zero. |
| `fn isqrtInt(n: int) -> int` | The floor of the square root of `n`, or `0` when `n` is negative. |
| `fn sortInts(xs: List<int>)` | `xs` sorted ascending in place (insertion sort). |
| `fn isPrime(n: int) -> bool` | Whether `n` is prime. `false` for every `n < 2`. |
| `fn primesUpTo(limit: int) -> List<int>` | Every prime at most `limit`, ascending; empty when `limit < 2`. |
| `fn primeCount(limit: int) -> int` | The number of primes at most `limit` (`pi(limit)`). |
| `fn nthPrime(index: int) -> int?` | The prime at zero-based `index` (`nthPrime(0)` is 2); `none` when `index` is negative. |
| `fn nextPrime(n: int) -> int` | The smallest prime greater than `n` (`2` below that). |
| `fn prevPrime(n: int) -> int?` | The largest prime less than `n`; `none` when `n <= 2`. |
| `fn factorize(n: int) -> List<int>?` | The prime factorization of `n` in ascending order, with multiplicity; empty for 1 and `none` when `n < 1`. |
| `fn primeFactors(n: int) -> List<int>?` | The distinct prime factors of `n` in ascending order; empty for 1 and `none` when `n < 1`. |
| `fn smallestPrimeFactor(n: int) -> int?` | The smallest prime dividing `n`; `none` when `n < 2`. |
| `fn largestPrimeFactor(n: int) -> int?` | The largest prime dividing `n`; `none` when `n < 2`. |
| `fn divisors(n: int) -> List<int>?` | Every positive divisor of `n`, ascending; `none` when `n < 1`. |
| `fn properDivisors(n: int) -> List<int>?` | Every positive divisor of `n` except `n` itself, ascending; `none` when `n < 1`. |
| `fn divisorCount(n: int) -> int?` | The number of positive divisors of `n`; `none` when `n < 1`. |
| `fn divisorSum(n: int) -> int?` | The sum of the positive divisors of `n` (`sigma_1`); `none` when `n < 1`. |
| `fn aliquotSum(n: int) -> int?` | The sum of the proper divisors of `n` (the aliquot sum); `none` when `n < 1`. |
| `fn eulerPhi(n: int) -> int?` | Euler's totient `phi(n)`, the count of values in `1..n` coprime to `n`; `none` when `n < 1`. |
| `fn mobius(n: int) -> int?` | The Moebius function: `0` when `n` has a squared prime factor, otherwise `-1` or `1` according to the parity of the distinct prime count; `none` when `n < 1`. |
| `fn radical(n: int) -> int?` | The product of the distinct prime factors of `n` (its radical); `none` when `n < 1`. |
| `fn isSquareFree(n: int) -> bool` | Whether no prime divides `n` twice; `false` when `n < 1`. |
| `fn isCoprime(a: int, b: int) -> bool` | Whether `a` and `b` share no positive divisor above 1. |
| `fn isPerfect(n: int) -> bool` | Whether `n` equals the sum of its proper divisors; `false` when `n < 2`. |
| `fn isAbundant(n: int) -> bool` | Whether the proper divisors of `n` sum to more than `n`; `false` when `n < 2`. |
| `fn isDeficient(n: int) -> bool` | Whether the proper divisors of `n` sum to less than `n`; `false` when `n < 2`. |
| `fn render(xs: List<int>) -> string` | A compact rendering of an `int` list: `[2, 3, 5]`. |

