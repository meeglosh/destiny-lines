export interface Env {
  PALMS: R2Bucket;
  NARRATIONS?: R2Bucket;
  NARRATION_ENABLED?: string;

  DATABASE_URL: string;
  JWT_SECRET: string;
  OPENAI_API_KEY: string;

  R2_ACCOUNT_ID: string;
  R2_ACCESS_KEY_ID: string;
  R2_SECRET_ACCESS_KEY: string;
  R2_BUCKET: string;

  DEV_ACCEPT_UNVERIFIED?: string;
}
