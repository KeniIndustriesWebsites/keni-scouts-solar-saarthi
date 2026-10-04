import { type EmailOtpType } from '@supabase/supabase-js';
import { type NextRequest, NextResponse } from 'next/server';
import { createClient } from '@/lib/supabase/server';
export async function GET(request: NextRequest){
  const tokenHash=request.nextUrl.searchParams.get('token_hash');
  const type=request.nextUrl.searchParams.get('type');
  const code=request.nextUrl.searchParams.get('code');
  const client=await createClient();
  if(client){
    if(tokenHash&&type&&['email','signup','magiclink'].includes(type)){
      const {error}=await client.auth.verifyOtp({token_hash:tokenHash,type:type as EmailOtpType});
      if(!error)return NextResponse.redirect(new URL('/dashboard',request.url));
    }
    if(code){const {error}=await client.auth.exchangeCodeForSession(code);if(!error)return NextResponse.redirect(new URL('/dashboard',request.url));}
  }
  return NextResponse.redirect(new URL('/login?error=confirmation',request.url));
}
