# Rich Digital Consulting — Technical Test

Monorepo for the technical test application.

## Structure

- `mobilleapp/` — Flutter mobile application
- `mobileappbackend/` — NestJS backend API

## Getting started

### Backend

```bash
cd mobileappbackend
cp .env.example .env
npm install
npm run start:dev
```

### Mobile app

```bash
cd mobilleapp
flutter pub get
flutter run
```
