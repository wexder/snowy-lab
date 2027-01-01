{
  ...
}:
{
  programs.git = {
    enable = true;
    lfs.enable = true;
    signing.format = null;
    settings = {
      user = {
        email = "wexder19@gmail.com";
        name = "Vladimir Zahradnik";
      };
      pull = {
        rebase = true;
      };
      rebase = {
        autoStash = true;
      };

    };
  };
}
