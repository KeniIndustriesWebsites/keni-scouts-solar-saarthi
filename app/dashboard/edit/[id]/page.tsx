import Link from 'next/link';
import { notFound, redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { getIdentity } from '@/lib/queries';
import { SubmissionForm } from '@/components/forms';
import { Submission } from '@/lib/types';
export default async function EditSubmission({params}:{params:Promise<{id:string}>}){const identity=await getIdentity();if(!identity)redirect('/login');const {id}=await params;const client=await createClient();const {data}=await client!.from('submissions').select('*').eq('id',id).eq('author_id',identity.user.id).single();if(!data)notFound();const item=data as Submission;return <div className="container"><div className="form-shell"><Link href="/dashboard" className="text-link">← My dashboard</Link><h1 style={{marginTop:23}}>Edit your {item.kind}.</h1><p>When you save, this item goes back to the admin review queue.</p><SubmissionForm kind={item.kind} existing={item} parentId={item.parent_id??undefined}/></div></div>}
