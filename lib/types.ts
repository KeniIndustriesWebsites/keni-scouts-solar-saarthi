export type Status = 'pending' | 'approved' | 'rejected';
export type Kind = 'task' | 'question' | 'answer' | 'feedback' | 'contact' | 'deletion';
export type Profile = { id: string; display_name: string; unit: string; state: string; role: 'member' | 'admin'; suspended: boolean; date_of_birth?: string };
export type Submission = { id: string; author_id: string | null; kind: Kind; title: string; body: string; state: string; unit: string; location: string; activity_date: string | null; sdgs: number[]; photos: string[]; status: Status; rejection_reason: string | null; verified: boolean; publish_feedback: boolean; parent_id: string | null; created_at: string; is_placeholder: boolean; consent: boolean; is_overdue?: boolean };
export type Content = { id: string; slug: string; kind: 'learn' | 'event' | 'resource'; title: string; summary: string; body: string; topic: string; event_date: string | null; location: string; published: boolean; is_placeholder: boolean; diagram_path?: string; quiz?: Quiz | null; resource_path?: string; download_url?: string };
export type Quiz = { question: string; options: string[]; answer: number; explanation: string };
