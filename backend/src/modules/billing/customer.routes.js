// Read-only customer lookup used to autofill invoice details. Customers are created only by invoices.
const router=require('express').Router();
const db=require('../../config/db');const {ok}=require('../../utils/apiResponse');
router.get('/search',async(req,res,next)=>{try{
 const phone=String(req.query.phone||'').trim();
 const {rows}=await db.query(`SELECT id,name,phone,dob,email FROM customers WHERE phone=$1 LIMIT 1`,[phone]);
 return ok(res,rows[0]||null);
}catch(e){next(e)}});
module.exports=router;
