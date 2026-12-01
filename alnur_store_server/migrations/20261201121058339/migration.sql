BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "nupe_media_chunk" (
    "id" bigserial PRIMARY KEY,
    "fileId" bigint NOT NULL,
    "chunkIndex" bigint NOT NULL,
    "data" bytea NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "nupe_media_chunk_file_chunk_idx" ON "nupe_media_chunk" USING btree ("fileId", "chunkIndex");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "nupe_media_file" (
    "id" bigserial PRIMARY KEY,
    "uploadId" text NOT NULL,
    "kind" text NOT NULL,
    "size" bigint NOT NULL,
    "chunkSize" bigint NOT NULL,
    "path" text,
    "storage" text NOT NULL DEFAULT 'database'::text,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "nupe_media_file_upload_idx" ON "nupe_media_file" USING btree ("uploadId");
CREATE UNIQUE INDEX "nupe_media_file_path_idx" ON "nupe_media_file" USING btree ("path");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "nupe_media_chunk"
    ADD CONSTRAINT "nupe_media_chunk_fk_0"
    FOREIGN KEY("fileId")
    REFERENCES "nupe_media_file"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR alnur_store
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('alnur_store', '20261201121058339', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261201121058339', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260129180959368', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260129180959368', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20260213194423028', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260213194423028', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20260129181112269', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260129181112269', "timestamp" = now();


COMMIT;
