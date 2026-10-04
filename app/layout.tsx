import type { Metadata } from 'next';
import { Nunito } from 'next/font/google';
import { Navigation } from '@/components/navigation';
import { Footer } from '@/components/footer';
import { getIdentity } from '@/lib/queries';
import './globals.css';
const nunito=Nunito({subsets:['latin'],display:'swap',variable:'--font-nunito'});
export const metadata:Metadata={title:{default:'Scouts Solar Saarthi — Small steps. Sunny futures.',template:'%s | Scouts Solar Saarthi'},description:'Learn about renewable energy, share Scouts Solar Saarthi activities, and help build a brighter future with a safe, moderated community.',icons:{icon:'/favicon.svg'}};
export default async function RootLayout({children}:{children:React.ReactNode}){const identity=await getIdentity();return <html lang="en"><body className={nunito.variable}><Navigation signedIn={!!identity} admin={identity?.profile?.role==='admin'}/><main id="main">{children}</main><Footer/></body></html>;}
