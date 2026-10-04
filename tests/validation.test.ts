import test from 'node:test';
import assert from 'node:assert/strict';
import { isAdult, noLinks, submissionSchema } from '../lib/validation';
const today=new Date('2026-10-04T06:00:00Z');
test('adult gate handles the exact 18th birthday and invalid dates',()=>{
 assert.equal(isAdult('2008-10-04',today),true);
 assert.equal(isAdult('2008-10-05',today),false);
 assert.equal(isAdult('2008-02-30',today),false);
 assert.equal(isAdult('1900-01-01',today),true);
});
test('plain text rejects web addresses',()=>{
 assert.equal(noLinks('Our unit learned about solar energy.'),true);
 for(const value of ['https://example.com','www.example.org','example.info','someone@example.co.uk']) assert.equal(noLinks(value),false,value);
});
test('tasks need SDGs and photo consent',()=>{
 const input={kind:'task',title:'Solar lantern activity',body:'We observed a ready-made lantern.',state:'Karnataka',unit:'Example unit',location:'Bengaluru',activity_date:'2026-10-02',sdgs:[7],photos:['owner/photo.jpg'],parent_id:null,consent:false};
 assert.equal(submissionSchema.safeParse(input).success,false);
 assert.equal(submissionSchema.safeParse({...input,consent:true}).success,true);
 assert.equal(submissionSchema.safeParse({...input,consent:true,sdgs:[]}).success,false);
 assert.equal(submissionSchema.safeParse({...input,consent:true,photos:['a','b','c','d','e','f']}).success,false);
});
