This is the Deskbuddy Next.js website.

## Getting Started

First, run the development server:

```bash
npm run dev
# or
yarn dev
# or
pnpm dev
# or
bun dev
```

Open [http://localhost:3000](http://localhost:3000) with your browser to see the result.

## Supabase Marketplace

1. Create a Supabase project.
2. Run `supabase/migrations/20261223000000_marketplace.sql` in the Supabase SQL editor.
3. Copy `website/.env.example` to `website/.env.local`.
4. Set `NEXT_PUBLIC_SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`.
5. Upload `.zip` or extracted sprite packs to the private `sprite-packs` Storage bucket.
6. Insert marketplace rows into `marketplace_packs`, using `storage_path` for a Supabase file or `google_drive_url` for a Google Drive download link.
7. Insert one SHA-256 hash of each buyer's unlock code into `marketplace_unlock_codes`.

## Community Pack Moderation

1. Create the admin account in Supabase Auth using `dineshmunagala670@gmail.com`.
2. Set `ADMIN_EMAIL=dineshmunagala670@gmail.com` and `SUPABASE_SERVICE_ROLE_KEY` in Vercel.
3. Open `/admin` and sign in with the Supabase Auth password.
4. Approve or reject community submissions from the moderation dashboard.

## Learn More

To learn more about Next.js, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.

You can check out [the Next.js GitHub repository](https://github.com/vercel/next.js) - your feedback and contributions are welcome!

## Deploy on Vercel

The easiest way to deploy your Next.js app is to use the [Vercel Platform](https://vercel.com/new?utm_medium=default-template&filter=next.js&utm_source=create-next-app&utm_campaign=create-next-app-readme) from the creators of Next.js.

Check out our [Next.js deployment documentation](https://nextjs.org/docs/app/building-your-application/deploying) for more details.
