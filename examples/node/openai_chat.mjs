// Run `npm install openai`, then `node examples/node/openai_chat.mjs`.
import OpenAI from 'openai';

const apiKey = process.env.PRISMGRID_API_KEY;
if (!apiKey) throw new Error('Set PRISMGRID_API_KEY first.');
const client = new OpenAI({ apiKey, baseURL: 'https://prismgridapi.com/v1' });
const response = await client.chat.completions.create({
  model: process.env.PRISMGRID_MODEL || 'gpt-6.2-sol',
  messages: [{ role: 'user', content: 'Hello!' }],
});
console.log(response.choices[0]?.message.content);
