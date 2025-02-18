using System.Security.Cryptography;
using System.Text;

namespace Compartido.Configuraciones
{
    public static class Seguridad
    {
        private static string key = "2Co_NN3_kT4%QeRuI=098_ASDFGghjkl123&%MNBVzxcvblkj5678KJHGfd&_asdfGHJpoiUYTRqwe=#$%45609812olikujyhtgXCVBNrfedwsAQmjuNHYbgtVFRcdeXSWzaq";

        public static string Encriptar(string texto)
        {
            try
            {
                byte[] encryptedBytes = null;
                byte[] UTFTexto = Encoding.UTF8.GetBytes(texto);
                byte[] UTFKey = Encoding.UTF8.GetBytes(key);
                UTFKey = SHA256.Create().ComputeHash(UTFKey);
                byte[] saltBytes = new byte[] { 2, 1, 7, 3, 6, 4, 8, 5 };

                using (MemoryStream ms = new MemoryStream())
                {
                    using (RijndaelManaged AES = new RijndaelManaged())
                    {
                        AES.KeySize = 256;
                        AES.BlockSize = 128;

                        var rKey = new Rfc2898DeriveBytes(UTFKey, saltBytes, 1000);
                        AES.Key = rKey.GetBytes(AES.KeySize / 8);
                        AES.IV = rKey.GetBytes(AES.BlockSize / 8);
                        AES.Mode = CipherMode.CBC;

                        using (var cs = new CryptoStream(ms, AES.CreateEncryptor(), CryptoStreamMode.Write))
                        {
                            cs.Write(UTFTexto, 0, UTFTexto.Length);
                            cs.Close();
                        }
                        encryptedBytes = ms.ToArray();
                    }
                }
                return Convert.ToBase64String(encryptedBytes);
            }
            catch (Exception Ex)
            {

                return Ex.Message;
            }

        }

        public static string DesEncriptar(string texto)
        {
            try
            {
                byte[] decryptedBytes = Convert.FromBase64String(texto);
                byte[] passwordBytesdecrypt = Encoding.UTF8.GetBytes(key);
                passwordBytesdecrypt = SHA256.Create().ComputeHash(passwordBytesdecrypt);
                byte[] saltBytes = new byte[] { 2, 1, 7, 3, 6, 4, 8, 5 };

                using (MemoryStream ms = new MemoryStream())
                {
                    using (RijndaelManaged AES = new RijndaelManaged())
                    {
                        AES.KeySize = 256;
                        AES.BlockSize = 128;

                        var rKey = new Rfc2898DeriveBytes(passwordBytesdecrypt, saltBytes, 1000);
                        AES.Key = rKey.GetBytes(AES.KeySize / 8);
                        AES.IV = rKey.GetBytes(AES.BlockSize / 8);

                        AES.Mode = CipherMode.CBC;

                        using (var cs = new CryptoStream(ms, AES.CreateDecryptor(), CryptoStreamMode.Write))
                        {
                            cs.Write(decryptedBytes, 0, decryptedBytes.Length);
                            cs.Close();
                        }
                        decryptedBytes = ms.ToArray();
                    }
                }

                return Encoding.UTF8.GetString(decryptedBytes);
            }
            catch (Exception Ex)
            {
                return Ex.Message;
            }
        }
    }
}
