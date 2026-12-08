import { SignJWT, jwtVerify } from 'jose';

function secret() {
  const value = process.env.SHARE_TOKEN_SECRET;
  if (!value || value.length < 32) throw new Error('SHARE_TOKEN_SECRET 必須至少 32 個字元');
  return new TextEncoder().encode(value);
}

export async function makeShareToken(shareId: string) {
  return new SignJWT({ shareId, scope: 'playlist:listen' })
    .setProtectedHeader({ alg: 'HS256' }).setIssuedAt().setExpirationTime('12h').sign(secret());
}

export async function readShareToken(token: string, shareId: string) {
  const { payload } = await jwtVerify(token, secret());
  return payload.shareId === shareId && payload.scope === 'playlist:listen';
}
