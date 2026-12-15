// A braced initializer list for a vector lays its components out in order,
// whether they are spelled as scalars or as sub-vectors, and an unspecified
// trailing component is tail-padded with the element type's default value.
//
// Before this was fixed, the list was reinterpreted as a constructor call, so
// `{ 1, int2(2, 3) }` initialized an `int4` to `{ 1, 1, 2, 3 }` — the scalar
// matched the `__init(vector<T,2>, vector<T,2>)` overload through the
// implicit scalar-to-vector splat, which duplicated it — while `{ 1, 2, 3 }`
// produced `{ 1, 2, 3, 0 }`. The layout of a vector must not depend on how
// its components were spelled.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<int> outputBuffer;

// Encode a vector's components into one scalar so the layout is observable.
int encode4(int4 v)
{
    return v.x * 1000 + v.y * 100 + v.z * 10 + v.w;
}

int encode3(int3 v)
{
    return v.x * 100 + v.y * 10 + v.z;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // A list of scalars tail-pads with 0.
    int4 v0 = { 1, 2, 3 };
    outputBuffer[0] = encode4(v0);
    // CHECK: 1230

    // The same components with the middle two spelled as a sub-vector used
    // to duplicate the scalar, producing 1123.
    int4 v1 = { 1, int2(2, 3) };
    outputBuffer[1] = encode4(v1);
    // CHECK: 1230

    // The same components with the first two spelled as a sub-vector used
    // to duplicate the trailing scalar, producing 1233.
    int4 v2 = { int2(1, 2), 3 };
    outputBuffer[2] = encode4(v2);
    // CHECK: 1230

    // A shorter list of scalars tail-pads in the same way.
    int4 v3 = { 1, 2 };
    outputBuffer[3] = encode4(v3);
    // CHECK: 1200

    // A single listed component is tail-padded too; it used to be splatted
    // through the scalar constructor, producing 1111.
    int4 v4 = { 1 };
    outputBuffer[4] = encode4(v4);
    // CHECK: 1000

    // Fully specified lists keep their layout.
    int4 v5 = { int2(4, 5), int2(6, 7) };
    outputBuffer[5] = encode4(v5);
    // CHECK: 4567

    int4 v6 = { int3(8, 9, 1), 2 };
    outputBuffer[6] = encode4(v6);
    // CHECK: 8912

    // Nested initializer lists flatten the same way.
    int3 v7 = { { 1, 4 }, 5 };
    outputBuffer[7] = encode3(v7);
    // CHECK: 145

    int3 v8 = { 1, int2(2, 3) };
    outputBuffer[8] = encode3(v8);
    // CHECK: 123
}
