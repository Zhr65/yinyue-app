"""逐行复刻 Swift Crypto.swift 的 BigInt 模幂算法并与 Python pow 交叉验证。

Swift 无法在 Windows 上链接 Apple Foundation 运行，因此用等价 Python 实现
验证算法本身（含 shiftedLeft / mod / bitWidth / * / hex）的正确性。
"""
import random
import re
import sys

sys.path.insert(0, r'D:\AI\coda\re\tunefree')
import tf_crypto

SWIFT = open(r'D:\AI\coda\ios-app\Sources\Crypto.swift', encoding='utf-8').read()
MOD_HEX = re.search(r'modulusHex =\s*"([0-9a-f]+)"', SWIFT).group(1)


def from_bytes(bs):
    """Swift BigInt(bytes:) 语义：入参为大端字节序，内部按小端 limb 组装。"""
    little = list(bs)[::-1]
    limbs = []
    for i in range(0, len(little), 4):
        v = 0
        for k in range(4):
            if i + k < len(little):
                v |= little[i + k] << (8 * k)
        limbs.append(v)
    return trim(limbs)


def from_hex_big_endian(h):
    """Swift BigInt.init(hex:) = init(bytes: 大端字节)。"""
    return from_bytes(bytes.fromhex(h))


def trim(ls):
    while len(ls) > 1 and ls[-1] == 0:
        ls.pop()
    return ls


def bitwidth(ls):
    """Swift: (limbs.count - 1) * 32 + (32 - top.leadingZeroBitCount) == top.bit_length()."""
    l = trim(list(ls))
    last = l[-1]
    if last == 0:
        return 0
    return (len(l) - 1) * 32 + last.bit_length()


def shifted_left(ls, shift):
    ws, bs = divmod(shift, 32)
    out = [0] * (len(ls) + ws + 1)
    for i, v in enumerate(ls):
        out[i + ws] |= (v << bs) & 0xFFFFFFFF
        if bs > 0:
            out[i + ws + 1] |= v >> (32 - bs)
    return trim(out)


def mul(a, b):
    out = [0] * (len(a) + len(b))
    for i, x in enumerate(a):
        carry = 0
        for j, y in enumerate(b):
            cur = out[i + j] + x * y + carry
            out[i + j] = cur & 0xFFFFFFFF
            carry = cur >> 32
        k = i + len(b)
        while carry > 0 and k < len(out):
            cur = out[k] + carry
            out[k] = cur & 0xFFFFFFFF
            carry = cur >> 32
            k += 1
    return trim(out)


def val(ls):
    return sum(v << (32 * i) for i, v in enumerate(ls))


def mod(a, m):
    rem = trim(list(a))
    mb = bitwidth(m)
    assert mb > 0
    while bitwidth(rem) >= mb:
        shift = bitwidth(rem) - mb
        sub = shifted_left(m, shift)
        if val(sub) > val(rem) and shift > 0:
            shift -= 1
            sub = shifted_left(m, shift)
        if val(sub) > val(rem):
            break
        borrow = 0
        out = [0] * max(len(rem), len(sub))
        for i in range(len(out)):
            x = rem[i] if i < len(rem) else 0
            y = sub[i] if i < len(sub) else 0
            d = x - y - borrow
            if d < 0:
                out[i] = (d + (1 << 32)) & 0xFFFFFFFF
                borrow = 1
            else:
                out[i] = d & 0xFFFFFFFF
                borrow = 0
        assert borrow == 0, "borrow underflow"
        rem = trim(out)
    return rem


def modpow(base_bytes, n_hex, exp=65537):
    n = from_hex_big_endian(n_hex)
    b = trim(list(from_bytes(base_bytes)))
    res = [1]
    while exp > 0:
        if exp & 1:
            res = mod(mul(res, b), n)
        b = mod(mul(b, b), n)
        exp >>= 1
    if len(res) < 64:
        res = [0] * (64 - len(res)) + res
    return ''.join(f'{x:08x}' for x in reversed(res))[:256]


def main():
    cases = [
        b'abcdefghijklmnop'[::-1],
        b'0123456789abcdef'[::-1],
        b'ZZZZZZZZZZZZZZZZ'[::-1],
        b'0123456789ABCDEF'[::-1],
    ]
    rng = random.Random(42)
    alphabet = b'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    for _ in range(30):
        cases.append(bytes(rng.choice(alphabet) for _ in range(16))[::-1])
    ok = 0
    for c in cases:
        got = modpow(c, MOD_HEX)
        want = format(pow(int.from_bytes(c, 'big'), 65537, int(MOD_HEX, 16)), '0256x')
        if got != want:
            print('MISMATCH', c, '\n got ', got, '\n want', want)
            return 1
        ok += 1
    print(f'[BigInt] {ok}/{len(cases)} cases match Python pow exactly')
    # 关键交叉：与 tf_crypto._rsa_encrypt 对比
    secret = b'abcdefghijklmnop'
    got = modpow(secret[::-1], MOD_HEX)
    want = tf_crypto._rsa_encrypt(secret[::-1])
    print('[RSA] matches tf_crypto:', got == want)
    return 0 if got == want else 1


if __name__ == '__main__':
    sys.exit(main())
