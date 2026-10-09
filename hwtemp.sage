####################
# Author: Keng-Yu Chen
# Email: keng-yu.chen@epfl.ch
# Last modified: 2026-10-09
####################

import sys
import hashlib
import random, string


def eprint(*args, **kwargs):
    '''
    Print to stderr instead of stdout; used for the template answers.

    Arguments:
        Same as print.

    Returns:
        None.
    '''
    print(*args, file=sys.stderr, **kwargs)


def kgen(secpar = 256):
    '''
    Generate a key pair.

    Arguments:
        secpar: bit length of the prime p.

    Returns:
        A tuple (sk, pk) with sk = (x, p) and pk = (y, p), where p is a random
        secpar-bit prime, x is in [2, p] with gcd(x, p-1) = 1, and
        y = x^x mod p with y != 1.
    '''
    p = random_prime(2^secpar, None, 2^(secpar-1))
    y = 1
    while y == 1:
        x = randint(2, p)
        while gcd(x, p-1) != 1:
            x = randint(2, p)
        y = Mod(x, p)^x
    return (x, p), (y, p)


def H(m: str) :
    '''
    Hash a message with SHA-256.

    Arguments:
        m: message (str), encoded in UTF-8 before hashing.

    Returns:
        The SHA-256 digest of m as a big-endian integer.
    '''
    return int.from_bytes(hashlib.sha256(m.encode()).digest(), 'big')


def sign(sk, m):
    '''
    Sign a message.

    Arguments:
        sk: secret key (x, p) from kgen.
        m: message (str).

    Returns:
        A signature (r, s), where r is an element of Z/pZ and s an element of
        Z/nZ with n = p(p-1). A fresh random k is used for each signature.
    '''
    x, p = int(sk[0]), int(sk[1])
    h = H(m)
    n = p * (p-1)
    k = randint(2, p)
    while gcd(k, p-1) != 1:
        k = randint(2, p)
    xhk = -1 * x * Mod(h, p-1) + Mod(k, p-1)
    invxk = Mod(x, p-1)^(-1 * k)
    r = Mod(x, p)^(xhk * invxk)
    s = Mod(r, n) * (Mod(x, n)^k)
    return r, s


def vrfy(pk, m, sigma):
    '''
    Verify a signature.

    Arguments:
        pk: public key (y, p) from kgen.
        m: message (str).
        sigma: signature (r, s), e.g. from sign.

    Returns:
        1 if y^(r*H(m)) * r^(s+r) = s^r mod p (exponents taken mod p-1), else 0.
    '''
    y, p = int(pk[0]), int(pk[1])
    h = H(m)
    r, s = int(sigma[0]), int(sigma[1])
    rh = Mod(r*h, p-1)
    sr = Mod(s+r, p-1)
    a = Mod(y, p)^(rh) * Mod(r, p)^(sr)
    b = Mod(s, p)^r
    if a == b:
        return 1
    else:
        return 0


def main(seed=None):
    '''
    Template of an exercise for compiler.py: generate the parameters and
    template answers of one student.

    Usage (command line, as run by compiler.py):
        sage hwtemp.sage <seed>

    Arguments:
        seed: integer seed of the student. It seeds both the Sage and the
            Python random generators, so the same seed gives the same output.

    Returns:
        None. Parameters are printed to stdout with print, and template answers
        to stderr with eprint, one per line in the format Q{x}{y}_{z}=value,
        e.g. Q1a_m='abc' (use {!r} so that the value can be read back by Python).
    '''
    # Seed the Sage random generator.
    set_random_seed(seed)

    # Seed the Python random generator.
    random.seed(seed)

    # Replace the code below with your own exercise.

    Q1a_sk, Q1a_pk = kgen()
    Q1a_x, Q1a_p = Q1a_sk[0], Q1a_sk[1]
    Q1a_y = Q1a_pk[0]
    Q1a_m = ''.join(random.choice(string.ascii_letters) for _ in range(16))
    Q1a_r, Q1a_s = sign(Q1a_sk, Q1a_m)

    print("Q1a_x={!r}".format(Q1a_x))

    print("Q1a_p={!r}".format(Q1a_p))

    print("Q1a_m={!r}".format(Q1a_m))

    print("Q1a_y={!r}".format(Q1a_y))

    eprint("Q1a_r={!r}".format(Q1a_r))
    eprint("Q1a_s={!r}".format(Q1a_s))

    # Check that the template signature verifies.
    assert(vrfy(Q1a_pk, Q1a_m, [Q1a_r, Q1a_s]))

    Q1b_sk, Q1b_pk = kgen()
    Q1b_x, Q1b_p = Q1b_sk[0], Q1b_sk[1]
    Q1b_y = Q1b_pk[0]
    Q1b_m = ''.join(random.choice(string.ascii_letters) for _ in range(16))
    Q1b_r, Q1b_s = sign(Q1b_sk, Q1b_m)

    print("Q1b_y={!r}".format(Q1b_y))

    print("Q1b_p={!r}".format(Q1b_p))

    print("Q1b_m={!r}".format(Q1b_m))

    eprint("Q1b_r={!r}".format(Q1b_r))
    eprint("Q1b_s={!r}".format(Q1b_s))

    # Check that the intended solution produces a valid signature.
    xf = crt(1, int(Q1b_y), int(Q1b_p-1), int(Q1b_p))
    rf, sf = sign((int(xf), Q1b_p), Q1b_m)
    assert(vrfy(Q1b_pk, Q1b_m, [rf, sf]))


if __name__ == '__main__':
    main(int(sys.argv[1]))
