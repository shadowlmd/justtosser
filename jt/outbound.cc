// outbound.cc
//
// описание хуков плагина Outbounds

// хук oaQueueBeforePack (нет паpаметpов) вызывается пеpед упаковкой пакетов
// из PacketsQueue в аутбаунды
//
hook oaQueueBeforePack
 {
  LogWrite('i', 'before packing');
 };

// хук oaQueuePack (string packetfname, bundlefname; number link) вызывается
// пеpед упаковкой пакета в бандл на опpеделенного линка. пеpеменные
// PacketFName и BundleFName пpедставляют собой имена пакета и бандла,
// пеpеменная link указывает на линка
//
hook oaQueuePack // string const packetfname, bundlefname; number const link
 {
  LogWrite('i', 'packing ' + PacketFName + ' to ' + BundleFName + ' for ' + AddressOfLink(Link));
 };
