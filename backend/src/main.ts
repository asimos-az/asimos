import { ConsoleLogger, StandardSchemaValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { AppModule } from './app.module.js';
import type { Env } from './config/env.js';

const isProd = process.env.NODE_ENV === 'production';

const app = await NestFactory.create<NestExpressApplication>(AppModule, {
  logger: new ConsoleLogger({
    json: isProd,
    logLevels: isProd ? ['log', 'warn', 'error', 'fatal'] : ['log', 'warn', 'error', 'fatal', 'debug'],
    redact: ['password', 'authorization', 'token'],
  }),
});
const config = app.get<ConfigService<Env, true>>(ConfigService);

app.set('trust proxy', 1); // Render terminates TLS in front of us
app.use(helmet());
app.enableCors({
  origin: config.get('CORS_ORIGINS', { infer: true }).split(',').map((o) => o.trim()).filter(Boolean),
  credentials: true,
});
app.setGlobalPrefix('api/v1', { exclude: ['health', 'ready'] });
app.useGlobalPipes(new StandardSchemaValidationPipe());
app.enableShutdownHooks();

const openApi = new DocumentBuilder()
  .setTitle('Asimos API')
  .setDescription('Vakansiya platforması — public, seeker, employer və admin API')
  .setVersion('1.0')
  .addBearerAuth()
  .build();
SwaggerModule.setup('docs', app, () => SwaggerModule.createDocument(app, openApi));

const server = app.getHttpServer();
server.keepAliveTimeout = 65_000;
server.headersTimeout = 66_000;

await app.listen(config.get('PORT', { infer: true }), '0.0.0.0');
