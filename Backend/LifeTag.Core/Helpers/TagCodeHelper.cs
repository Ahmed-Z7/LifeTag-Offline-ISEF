using System;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

namespace LifeTag.Core.Helpers
{
    public static class TagCodeHelper
    {
        // Unambiguous uppercase alphanumeric set (excludes 0/O, 1/I/L for physical bracelet readability)
        private const string ShortCodeAlphabet = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
        private static readonly Regex AlphanumericPinRegex = new("^[a-zA-Z0-9]{4,12}$", RegexOptions.Compiled);
        private static readonly Regex ShortCodeRegex = new("^[a-zA-Z0-9]{4,16}$", RegexOptions.Compiled);

        public static string GenerateShortCode(int length = 6)
        {
            Span<char> buffer = stackalloc char[length];
            for (var i = 0; i < length; i++)
            {
                buffer[i] = ShortCodeAlphabet[RandomNumberGenerator.GetInt32(ShortCodeAlphabet.Length)];
            }
            return new string(buffer);
        }

        public static bool IsValidPin(string? pin)
        {
            return !string.IsNullOrWhiteSpace(pin) && AlphanumericPinRegex.IsMatch(pin.Trim());
        }

        public static bool IsValidShortCode(string? shortCode)
        {
            return !string.IsNullOrWhiteSpace(shortCode) && ShortCodeRegex.IsMatch(shortCode.Trim());
        }

        public static string NormalizeShortCode(string shortCode)
        {
            return shortCode.Trim().ToUpperInvariant();
        }
    }
}
