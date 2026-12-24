import Fastify from 'fastify'
import cors from '@fastify/cors'
import pg from 'pg'
import argon2 from 'argon2'
import jwt from 'jsonwebtoken'

const app = Fastify()
await app.register(cors, { origin: true })
const db = new pg.Pool({ connectionString: process.env.DATABASE_URL })

const firstPlace = [
  {type:"Part",name:"Baseplate",position:[0,0,0],size:[100,1,100],anchored:true},
  {type:"SpawnLocation",name:"SpawnLocation",position:[0,1,0],size:[6,1,6],anchored:true}
]

// Register + First Place otomatis
app.post('/v1/auth/register', async (req) => {
  const hash = await argon2.hash(req.body.password)
  const r = await db.query(
    'INSERT INTO users(username,password_hash) VALUES($1,$2) RETURNING id',
    [req.body.username, hash])
  const userId = r.rows[0].id
  await db.query(
    'INSERT INTO games(owner_id,name,is_public,map_data) VALUES($1,$2,false,$3)',
    [userId, `Place Pertama ${req.body.username}`, JSON.stringify(firstPlace)])
  return { id: userId }
})

// Bikin place baru, unlimited
app.post('/v1/games', async (req) => {
  const g = await db.query(
    'INSERT INTO games(owner_id,name,is_public,map_data) VALUES($1,$2,false,$3) RETURNING id',
    [req.body.ownerId, req.body.name, JSON.stringify(firstPlace)])
  return { id: g.rows[0].id }
})

app.listen({ port: process.env.PORT || 3000, host: '0.0.0.0' })
