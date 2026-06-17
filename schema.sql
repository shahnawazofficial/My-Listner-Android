-- ─── SUPABASE DATABASE SCHEMA & RLS POLICIES ─────────────────────────────────
-- This script sets up the database tables, foreign key constraints,
-- enables Row-Level Security (RLS), and defines security policies.
-- Execute this script in the Supabase SQL Editor.

-- Enable UUID extension if not already enabled
create extension if not exists "uuid-ossp";

-- ─── 1. PROFILES TABLE ──────────────────────────────────────────────────────
create table if not exists public.profiles (
    id uuid references auth.users on delete cascade primary key,
    email text not null,
    display_name text,
    created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS on profiles
alter table public.profiles enable row level security;

-- Profiles Policies
create policy "Users can view own profile" 
    on public.profiles for select 
    using (auth.uid() = id);

create policy "Users can insert own profile" 
    on public.profiles for insert 
    with check (auth.uid() = id);

create policy "Users can update own profile" 
    on public.profiles for update 
    using (auth.uid() = id);

create policy "Users can delete own profile" 
    on public.profiles for delete 
    using (auth.uid() = id);


-- ─── 2. DIARY ENTRIES TABLE ─────────────────────────────────────────────────
create table if not exists public.entries (
    id bigint primary key, -- mapped to local_id
    user_id uuid references public.profiles(id) on delete cascade not null,
    title text,
    content text,
    mood text,
    created_at timestamp with time zone not null,
    updated_at timestamp with time zone not null
);

-- Enable RLS on entries
alter table public.entries enable row level security;

-- Entries Policies
create policy "Users can view own entries" 
    on public.entries for select 
    using (auth.uid() = user_id);

create policy "Users can insert own entries" 
    on public.entries for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own entries" 
    on public.entries for update 
    using (auth.uid() = user_id);

create policy "Users can delete own entries" 
    on public.entries for delete 
    using (auth.uid() = user_id);


-- ─── 3. ATTACHMENTS TABLE ───────────────────────────────────────────────────
create table if not exists public.attachments (
    id bigint primary key, -- mapped to local_id
    entry_id bigint references public.entries(id) on delete cascade not null,
    user_id uuid references public.profiles(id) on delete cascade not null,
    type text not null, -- 'image', 'audio', 'drawing', 'pdf'
    local_path text not null, -- stored as file_name
    cloud_url text,
    created_at timestamp with time zone not null
);

-- Enable RLS on attachments
alter table public.attachments enable row level security;

-- Attachments Policies
create policy "Users can view own attachments" 
    on public.attachments for select 
    using (auth.uid() = user_id);

create policy "Users can insert own attachments" 
    on public.attachments for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own attachments" 
    on public.attachments for update 
    using (auth.uid() = user_id);

create policy "Users can delete own attachments" 
    on public.attachments for delete 
    using (auth.uid() = user_id);


-- ─── 4. TAGS TABLE ──────────────────────────────────────────────────────────
create table if not exists public.tags (
    id bigint primary key, -- mapped to local_id
    user_id uuid references public.profiles(id) on delete cascade not null,
    name text not null,
    color text not null, -- mapped to colorHex
    created_at timestamp with time zone not null
);

-- Enable RLS on tags
alter table public.tags enable row level security;

-- Tags Policies
create policy "Users can view own tags" 
    on public.tags for select 
    using (auth.uid() = user_id);

create policy "Users can insert own tags" 
    on public.tags for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own tags" 
    on public.tags for update 
    using (auth.uid() = user_id);

create policy "Users can delete own tags" 
    on public.tags for delete 
    using (auth.uid() = user_id);


-- ─── 5. ENTRY TAGS JUNCTION TABLE ───────────────────────────────────────────
create table if not exists public.entry_tags (
    entry_id bigint references public.entries(id) on delete cascade,
    tag_id bigint references public.tags(id) on delete cascade,
    user_id uuid references public.profiles(id) on delete cascade not null,
    created_at timestamp with time zone not null,
    primary key (entry_id, tag_id)
);

-- Enable RLS on entry_tags
alter table public.entry_tags enable row level security;

-- Entry Tags Policies
create policy "Users can view own entry_tags" 
    on public.entry_tags for select 
    using (auth.uid() = user_id);

create policy "Users can insert own entry_tags" 
    on public.entry_tags for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own entry_tags" 
    on public.entry_tags for update 
    using (auth.uid() = user_id);

create policy "Users can delete own entry_tags" 
    on public.entry_tags for delete 
    using (auth.uid() = user_id);


-- ─── 6. BOOKS TABLE ─────────────────────────────────────────────────────────
create table if not exists public.books (
    id bigint primary key, -- mapped to local_id
    user_id uuid references public.profiles(id) on delete cascade not null,
    title text not null,
    description text,
    created_at timestamp with time zone not null
);

-- Enable RLS on books
alter table public.books enable row level security;

-- Books Policies
create policy "Users can view own books" 
    on public.books for select 
    using (auth.uid() = user_id);

create policy "Users can insert own books" 
    on public.books for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own books" 
    on public.books for update 
    using (auth.uid() = user_id);

create policy "Users can delete own books" 
    on public.books for delete 
    using (auth.uid() = user_id);


-- ─── 7. BOOK CHAPTERS TABLE ─────────────────────────────────────────────────
create table if not exists public.book_chapters (
    id bigint primary key, -- mapped to local_id
    book_id bigint references public.books(id) on delete cascade not null,
    user_id uuid references public.profiles(id) on delete cascade not null,
    title text not null,
    content text not null,
    order_index int not null,
    original_entry_id bigint references public.entries(id) on delete set null,
    created_at timestamp with time zone not null
);

-- Enable RLS on book_chapters
alter table public.book_chapters enable row level security;

-- Book Chapters Policies
create policy "Users can view own book_chapters" 
    on public.book_chapters for select 
    using (auth.uid() = user_id);

create policy "Users can insert own book_chapters" 
    on public.book_chapters for insert 
    with check (auth.uid() = user_id);

create policy "Users can update own book_chapters" 
    on public.book_chapters for update 
    using (auth.uid() = user_id);

create policy "Users can delete own book_chapters" 
    on public.book_chapters for delete 
    using (auth.uid() = user_id);


-- ─── 8. STORAGE BUCKETS SETUP ───────────────────────────────────────────────
-- Insert bucket metadata if it doesn't already exist
insert into storage.buckets (id, name, public) 
values 
    ('images', 'images', true),
    ('drawings', 'drawings', true),
    ('audio', 'audio', true),
    ('exports', 'exports', true)
on conflict (id) do nothing;

-- Storage Security Policies (Folder-level security based on auth.uid())
create policy "Allow users to upload own storage files"
    on storage.objects for insert
    with check (
        bucket_id in ('images', 'drawings', 'audio', 'exports') 
        and auth.uid()::text = (storage.foldername(name))[1]
    );

create policy "Allow users to update own storage files"
    on storage.objects for update
    using (
        bucket_id in ('images', 'drawings', 'audio', 'exports') 
        and auth.uid()::text = (storage.foldername(name))[1]
    );

create policy "Allow users to view own storage files"
    on storage.objects for select
    using (
        bucket_id in ('images', 'drawings', 'audio', 'exports') 
        and auth.uid()::text = (storage.foldername(name))[1]
    );

create policy "Allow users to delete own storage files"
    on storage.objects for delete
    using (
        bucket_id in ('images', 'drawings', 'audio', 'exports') 
        and auth.uid()::text = (storage.foldername(name))[1]
    );
