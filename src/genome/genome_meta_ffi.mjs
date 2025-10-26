import {
  Result$Ok,
  Result$Error,
} from '../gleam.mjs';

export function is_terminal() {
  try {
    if (process.stdout.isTTY) {
      return Result$Ok(true);
    } else {
      return Result$Ok(false);
    }
  } catch {
    return Result$Error(undefined)
  }
}
