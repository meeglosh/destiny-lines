import { X509Certificate, verify } from 'node:crypto';
import { Buffer } from 'node:buffer';

const APPLE_ROOT_G3 = '63343abfb89a6a03ebb57e9b3f5fa7be7c4f5c756f3017b3a8c488c3653e9179';
const PRODUCTS = ['com.destinylines.premium.monthly', 'com.destinylines.premium.yearly'];

/** Verify every certificate link, the pinned root, and the transaction signature. */
export function verifyAppleTransaction(jws: string): Record<string, unknown> | null {
  try {
    if (jws.length > 32000) return null;
    const parts = jws.split('.');
    if (parts.length !== 3) return null;
    const [headerPart, bodyPart, signaturePart] = parts;
    const header = JSON.parse(Buffer.from(headerPart, 'base64url').toString());
    if (header.alg !== 'ES256' || !Array.isArray(header.x5c) || header.x5c.length !== 3) return null;
    const chain = header.x5c.map((value: string) => new X509Certificate(Buffer.from(value, 'base64'))) as X509Certificate[];
    if (!certificateHasExtension(chain[0].raw, "2a864886f76364060b01") ||
        !certificateHasExtension(chain[1].raw, "2a864886f76364060201")) return null;
    const root = chain[2];
    if (root.fingerprint256.replaceAll(':', '').toLowerCase() !== APPLE_ROOT_G3) return null;
    const now = Date.now();
    for (let i = 0; i < chain.length; i++) {
      const cert = chain[i];
      if (now < Date.parse(cert.validFrom) || now > Date.parse(cert.validTo)) return null;
      if (i > 0 && !cert.ca) return null;
      const issuer = chain[Math.min(i + 1, chain.length - 1)];
      if (!cert.verify(issuer.publicKey)) return null;
    }
    if (!verify('sha256', Buffer.from(`${headerPart}.${bodyPart}`),
      { key: chain[0].publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(signaturePart, 'base64url'))) return null;
    const payload = JSON.parse(Buffer.from(bodyPart, 'base64url').toString());
    return validTransactionClaims(payload) ? payload : null;
  } catch { return null; }
}

export function validTransactionClaims(p: Record<string, unknown>): boolean {
  return p.bundleId === 'com.destiny-lines.app'
    && typeof p.productId === 'string' && PRODUCTS.includes(p.productId)
    && p.type === 'Auto-Renewable Subscription'
    && (p.environment === 'Sandbox' || p.environment === 'Production')
    && typeof p.originalTransactionId === 'string' && p.originalTransactionId.length > 0
    && typeof p.expiresDate === 'number' && Number.isFinite(p.expiresDate)
    && typeof p.signedDate === 'number' && p.signedDate <= Date.now() + 60000;
}

/** Reads only the signed certificate's Extensions field, not arbitrary byte matches. */
export function certificateHasExtension(der: Buffer, oidHex: string): boolean {
  type Element = { tag: number; start: number; end: number };
  const read = (offset: number, limit: number): Element => {
    if (offset + 2 > limit) throw new Error('Truncated DER');
    const tag = der[offset++];
    let length = der[offset++];
    if (length & 0x80) {
      const count = length & 0x7f;
      if (!count || count > 4 || offset + count > limit) throw new Error('Invalid DER length');
      length = 0;
      for (let i = 0; i < count; i++) length = length * 256 + der[offset++];
    }
    if (offset + length > limit) throw new Error('Invalid DER boundary');
    return { tag, start: offset, end: offset + length };
  };
  try {
    const cert = read(0, der.length);
    if (cert.tag !== 0x30) return false;
    const tbs = read(cert.start, cert.end);
    if (tbs.tag !== 0x30) return false;
    for (let pos = tbs.start; pos < tbs.end;) {
      const field = read(pos, tbs.end); pos = field.end;
      if (field.tag !== 0xa3) continue;
      const extensions = read(field.start, field.end);
      if (extensions.tag !== 0x30) return false;
      for (let e = extensions.start; e < extensions.end;) {
        const extension = read(e, extensions.end); e = extension.end;
        if (extension.tag !== 0x30) return false;
        const oid = read(extension.start, extension.end);
        if (oid.tag === 6 && Buffer.from(der.subarray(oid.start, oid.end)).toString('hex') === oidHex) return true;
      }
    }
  } catch { return false; }
  return false;
}
