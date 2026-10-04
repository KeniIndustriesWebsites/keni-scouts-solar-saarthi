import Link from 'next/link';
import { ArrowRight, Sun, ShieldCheck, Leaf, MapPin, CalendarDays } from 'lucide-react';
import { sdgNames, formatDate } from '@/lib/data';
export function SdgTags({sdgs}:{sdgs:number[]}){return <div className="tags">{sdgs.map(sdg=><span className={`sdg sdg-${sdg}`} key={sdg} title={sdgNames[sdg]}><span className="sdg-dot"/>SDG {sdg}</span>)}</div>;}
export function PageHeading({eyebrow,title,description,children}:{eyebrow?:string;title:string;description:string;children?:React.ReactNode}){return <div className="page-heading">{eyebrow&&<span className="eyebrow"><Sun size={15}/>{eyebrow}</span>}<h1>{title}</h1><p>{description}</p>{children}</div>;}
export function SampleNotice(){return <div className="sample-notice"><Leaf size={15}/><span>You’re exploring sample community content. These entries are placeholders.</span></div>;}
export function ReviewNote(){return <div className="review-note"><ShieldCheck size={19}/><p><strong>A safe space to share.</strong> Every task, question, and answer is reviewed before it appears. Our review target is 48 hours.</p></div>;}
export function TextLink({href,children}:{href:string;children:React.ReactNode}){return <Link className="text-link" href={href}>{children}<ArrowRight size={16}/></Link>;}
export function Meta({unit,state,date}:{unit?:string;state?:string;date?:string|null}){return <div className="meta">{unit&&<span><span className="unit-avatar">{unit[0]}</span>{unit}</span>}{state&&<span><MapPin size={13}/>{state}</span>}{date&&<span><CalendarDays size={13}/>{formatDate(date)}</span>}</div>;}
