final bwsp = {
  "ContainerShowSidebar": true,
  "ShowPathbar": false,
  "ShowStatusBar": false,
  "ShowTabView": false,
  "ShowToolbar": false,
  "SidebarWidth": 0,
  "WindowBounds": '{{100, 50}, {800,600}',
};

// Bacground Type 1 untuk solid color
// Background Type 2 untuk Image Bacground
// Dengan tambahan option :
// "backgroundImageAlias" : "path/to/bgImage"
final icvp = {
  "backgroundType": 1,
  "backgroundColorRed": 1,
  "backgroundColorGreen": 1,
  "backgroundColorBlue": 1,
  "showIconPreview": true,
  "showItemInfo": false,
  "textSize": 12,
  "iconSize": 12,
  "viewOptionsVersion": 1,
  "gridSpacingOffset": 0,
  "gridOffestX": 0,
  "gridOffestY": 0,
  "labelOnBottom": true,
  "arrangeBy": null,
};

// datatype long
// write ke entry buffer dengan Uint32BE
final vSrn = 0;

// Semua ditulis dalam Uint32BE ke buffer
// dengan struktur [filename][structureId][dataType][blob]
// iloc untuk icon location
//
