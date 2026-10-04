import Link from 'next/link';
import { redirect } from 'next/navigation';
import { getIdentity } from '@/lib/queries';
import { SubmissionForm } from '@/components/forms';
export default async function NewSubmission({searchParams}:{searchParams:Promise<{kind?:string}>}){const identity=await getIdentity();if(!identity)redirect('/login');if(!identity.profile?.date_of_birth)redirect('/dashboard');const {kind}=await searchParams;const question=kind==='question';return <div className="container"><div className="form-shell"><Link href="/dashboard" className="text-link">← My dashboard</Link><h1 style={{marginTop:23}}>{question?'Ask the community.':'Share your solar story.'}</h1><p>{question?'A thoughtful question can spark a great conversation.':'Tell us what your unit did, learned, and would like to try next.'}</p><SubmissionForm kind={question?'question':'task'}/></div></div>}
