import Link from 'next/link';
import { Sun } from 'lucide-react';
export default function NotFound(){return <div className="not-found"><Sun size={50} color="#6b8e4e"/><h1>We couldn’t find that page.</h1><p>Let’s head back to a brighter place.</p><Link href="/" className="button">Go home</Link></div>}
