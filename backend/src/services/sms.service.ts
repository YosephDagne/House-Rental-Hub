import { config } from '../config/env';
import { AppError } from '../utils/errors';

export interface SmsDeliveryResult {
  deliveredVia: 'afromessage' | 'twilio' | 'dev_console';
  devOtp?: string;
}

class SmsService {
  isConfigured(): boolean {
    return Boolean(this.getActiveProvider());
  }

  private getActiveProvider(): 'afromessage' | 'twilio' | null {
    const explicit = config.sms.provider;
    if (explicit === 'afromessage' && config.sms.afromessageToken) return 'afromessage';
    if (
      explicit === 'twilio' &&
      config.sms.twilioAccountSid &&
      config.sms.twilioAuthToken &&
      config.sms.twilioFromNumber
    ) {
      return 'twilio';
    }
    if (config.sms.afromessageToken) return 'afromessage';
    if (
      config.sms.twilioAccountSid &&
      config.sms.twilioAuthToken &&
      config.sms.twilioFromNumber
    ) {
      return 'twilio';
    }
    return null;
  }

  async sendOtpSms(phone: string, code: string, purposeLabel: string): Promise<SmsDeliveryResult> {
    const message = `BETORA: Your ${purposeLabel} verification code is ${code}. Valid for 10 minutes.`;
    const provider = this.getActiveProvider();

    if (provider === 'afromessage') {
      await this.sendViaAfroMessage(phone, message);
      return { deliveredVia: 'afromessage' };
    }

    if (provider === 'twilio') {
      await this.sendViaTwilio(phone, message);
      return { deliveredVia: 'twilio' };
    }

    if (config.nodeEnv === 'production') {
      throw new AppError(
        'SMS gateway is not configured on the server. Please configure AfroMessage or Twilio.',
        503
      );
    }

    // Local development fallback when no cellular SMS API key is configured
    console.log('====================================================');
    console.log(`  [BetHome OTP] ${purposeLabel.toUpperCase()} for ${phone}: ${code}`);
    console.log('  (Configure AFROMESSAGE_API_TOKEN or TWILIO_* in backend/.env to send real SMS)');
    console.log('====================================================');

    return {
      deliveredVia: 'dev_console',
      devOtp: code,
    };
  }

  private async sendViaAfroMessage(to: string, message: string): Promise<void> {
    const payload: Record<string, string> = {
      to,
      message,
    };
    if (config.sms.afromessageSender) {
      payload.sender = config.sms.afromessageSender;
    }
    if (config.sms.afromessageFrom) {
      payload.from = config.sms.afromessageFrom;
    }

    const res = await fetch('https://api.afromessage.com/api/send', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${config.sms.afromessageToken}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify(payload),
    });

    const data = (await res.json().catch(() => ({}))) as {
      acknowledge?: string;
      response?: { errors?: string[] };
    };

    if (!res.ok || data.acknowledge !== 'success') {
      const reason = data.response?.errors?.join(', ') || `HTTP ${res.status}`;
      throw new AppError(`Failed to send SMS via AfroMessage: ${reason}`, 502);
    }
  }

  private async sendViaTwilio(to: string, message: string): Promise<void> {
    const sid = config.sms.twilioAccountSid;
    const token = config.sms.twilioAuthToken;
    const auth = Buffer.from(`${sid}:${token}`).toString('base64');

    const params = new URLSearchParams({
      To: to,
      From: config.sms.twilioFromNumber,
      Body: message,
    });

    const res = await fetch(
      `https://api.twilio.com/2010-04-01/Accounts/${encodeURIComponent(sid)}/Messages.json`,
      {
        method: 'POST',
        headers: {
          Authorization: `Basic ${auth}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: params.toString(),
      }
    );

    if (!res.ok) {
      throw new AppError(`Failed to send SMS via Twilio (HTTP ${res.status})`, 502);
    }
  }
}

export const smsService = new SmsService();
