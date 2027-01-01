{ }:
{
  dns = {
    vpn = {
      "polar-fox" = "192.168.250.2";
      "snowball " = "192.168.250.3";
      "pixel" = "192.168.250.4";
      "walrus" = "192.168.250.5";
    };
    office = {
      "@" = "192.168.240.250";
      "nas" = "192.168.240.250";
      "seaweed" = "192.168.240.250";
      "s3" = "192.168.240.250";
      "nova" = "192.168.240.250";
      "grafana" = "192.168.240.250";
      "skyline" = "192.168.240.250";
      "console" = "192.168.240.250";
      "xao" = "192.168.240.250";
      "kvm" = "192.168.240.250";
      "home" = "192.168.240.250";
      "vpn1" = "192.168.240.193";
      "vpn2" = "192.168.240.178";
      "gitlab" = "192.168.240.99";
      "keycloak" = "192.168.240.57";
      "k8s-master" = "192.168.240.10";
      "xcp-ng-father" = "192.168.240.230";
      "xcp-ng-mother" = "192.168.240.42";
    };
    k8s = {
      "@" = "10.10.20.223";
      "*" = "10.10.20.223";
    };
  };
  caddy = {
    office = {
      "kvm.office.local-k8s.tech" = {
        port = 80;
        ip = "192.168.240.132";
      };
      "nas.office.local-k8s.tech" = {
        port = 80;
        ip = "192.168.240.112";
      };
      "seaweed.office.local-k8s.tech" = {
        port = 30300;
        ip = "192.168.240.112";
      };
      "s3.office.local-k8s.tech" = {
        port = 30373;
        ip = "192.168.240.112";
      };
      "nova.office.local-k8s.tech" = {
        port = 80;
        ip = "10.10.10.10";
        proxyExtraConfig = ''
          header_up X-Forwarded-Proto https
        '';
      };
      "grafana.office.local-k8s.tech" = {
        port = 3000;
        ip = "10.10.10.10";
      };
      "skyline.office.local-k8s.tech" = {
        port = 9999;
        ip = "10.10.10.10";
        proxyExtraConfig = ''
          header_up X-Forwarded-Proto https
        '';
      };
      "console.office.local-k8s.tech" = {
        port = 6080;
        ip = "10.10.10.10";
        proxyExtraConfig = ''
          header_up X-Forwarded-Proto https
        '';
      };
      "xao.office.local-k8s.tech" = {
        port = 80;
        ip = "192.168.240.107";
      };
      "home.office.local-k8s.tech" = {
        port = 8123;
        ip = "192.168.69.200";
      };
      "office.local-k8s.tech" = {
        port = 8082;
        ip = "localhost";
      };
    };
  };
}
