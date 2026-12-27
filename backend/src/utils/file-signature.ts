/**
 * Magic-byte (file signature) validation to prevent spoofed file extensions
 * and misleading Content-Type headers.
 */
export type ValidatedMediaKind = 'jpeg' | 'png' | 'webp' | 'pdf' | 'mp4' | 'mov' | 'webm' | 'avi' | 'mkv';

export function detectFileKind(buffer: Buffer): ValidatedMediaKind | null {
  if (!buffer || buffer.length < 12) return null;

  // JPEG: FF D8 FF
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'jpeg';
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    buffer[0] === 0x89 &&
    buffer[1] === 0x50 &&
    buffer[2] === 0x4e &&
    buffer[3] === 0x47 &&
    buffer[4] === 0x0d &&
    buffer[5] === 0x0a &&
    buffer[6] === 0x1a &&
    buffer[7] === 0x0a
  ) {
    return 'png';
  }

  // WEBP: "RIFF"...."WEBP"
  if (
    buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buffer.subarray(8, 12).toString('ascii') === 'WEBP'
  ) {
    return 'webp';
  }

  // PDF: "%PDF-"
  if (buffer.subarray(0, 5).toString('ascii') === '%PDF-') {
    return 'pdf';
  }

  // AVI: "RIFF"...."AVI "
  if (
    buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buffer.subarray(8, 12).toString('ascii') === 'AVI '
  ) {
    return 'avi';
  }

  // MKV / WebM (EBML header): 1A 45 DF A3
  if (
    buffer[0] === 0x1a &&
    buffer[1] === 0x45 &&
    buffer[2] === 0xdf &&
    buffer[3] === 0xa3
  ) {
    const headerSlice = buffer.subarray(0, Math.min(buffer.length, 64)).toString('ascii').toLowerCase();
    return headerSlice.includes('webm') ? 'webm' : 'mkv';
  }

  // ISO BMFF (MP4 / MOV): offset 4..8 == "ftyp"
  if (buffer.subarray(4, 8).toString('ascii') === 'ftyp') {
    const brand = buffer.subarray(8, 12).toString('ascii').toLowerCase();
    return brand.startsWith('qt') ? 'mov' : 'mp4';
  }

  return null;
}

const IMAGE_KINDS = new Set<ValidatedMediaKind>(['jpeg', 'png', 'webp']);
const DOC_KINDS = new Set<ValidatedMediaKind>(['jpeg', 'png', 'webp', 'pdf']);
const VIDEO_KINDS = new Set<ValidatedMediaKind>(['mp4', 'mov', 'webm', 'avi', 'mkv']);

export function isValidImageBuffer(buffer: Buffer): boolean {
  const kind = detectFileKind(buffer);
  return kind !== null && IMAGE_KINDS.has(kind);
}

export function isValidDocumentBuffer(buffer: Buffer): boolean {
  const kind = detectFileKind(buffer);
  return kind !== null && DOC_KINDS.has(kind);
}

export function isValidVideoBuffer(buffer: Buffer): boolean {
  const kind = detectFileKind(buffer);
  return kind !== null && VIDEO_KINDS.has(kind);
}
