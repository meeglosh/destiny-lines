import assert from 'node:assert/strict';
import { validTransactionClaims, verifyAppleTransaction, certificateHasExtension } from '../src/lib/appleTransaction.ts';
const claims = {bundleId:'com.destiny-lines.app', productId:'com.destinylines.premium.monthly', type:'Auto-Renewable Subscription',environment:'Sandbox',originalTransactionId:'123',expiresDate:Date.now()+3600000,signedDate:Date.now()};
assert.equal(validTransactionClaims(claims),true);
for(const replacement of [{bundleId:'other.app'}, {productId:'other.product'}, {type:'Consumable'}, {environment:'Xcode'}, {expiresDate:undefined}, {originalTransactionId:''}, {signedDate:Date.now()+3600000}]) {
  assert.equal(validTransactionClaims({...claims,...replacement}),false);
}
const enc = x => Buffer.from(JSON.stringify(x)).toString('base64url');
for(const invalid of ['', 'not.a.transaction', `${enc({alg:'none'})}.${enc(claims)}.x`, `${enc({alg:'ES256',x5c:['bogus','bogus','bogus']})}.${enc(claims)}.x`, 'x'.repeat(40000)]) {
  assert.equal(verifyAppleTransaction(invalid),null);
}
console.log('Apple transaction rejection and claim checks passed');

const oid = Buffer.from('2a864886f76364060b01','hex');
const tlv = (tag, bytes) => Buffer.concat([Buffer.from([tag,bytes.length]),bytes]);
const extensions=tlv(0xa3,tlv(0x30,tlv(0x30,tlv(6,oid))));
const cert=tlv(0x30,tlv(0x30,extensions));
assert.equal(certificateHasExtension(cert,oid.toString('hex')),true);
assert.equal(certificateHasExtension(tlv(0x30,tlv(0x30,tlv(4,oid))),oid.toString('hex')),false);
assert.equal(certificateHasExtension(cert.subarray(0,cert.length-1),oid.toString('hex')),false);
console.log('Certificate extension structure checks passed');
